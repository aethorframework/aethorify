# frozen_string_literal: true

require "yaml"

require_relative "../apply/applicator"
require_relative "../apply/body_apply"
require_relative "../apply/file_entry"
require_relative "../apply/file_history"
require_relative "../apply/legacy_copies"
require_relative "../apply/path_outcome"
require_relative "../apply/ruby_code"
require_relative "../apply/report"
require_relative "../apply/template_body"
require_relative "standing_holds"
require_relative "../gemfile/additions"
require_relative "../gemfile/catalog"
require_relative "../gemfile/removal"
require_relative "file_gap"
require_relative "file_group"
require_relative "superseded_group"
require_relative "switch"

module Aethorify
  module Capabilities
    GEMFILE = "Gemfile"

    # One file of a manifest: its app path, its template (relative to `templates`, the templates/
    # directory of the adapter that lists it), when `init` may write it (`convention` always,
    # `skip_existing` once), whether it is executable, and the names its code must use for the adapter's
    # other files to work (`needs:`, of a Ruby file).
    ManifestFile = Data.define(:path, :source, :force, :executable, :templates, :needs) do
      class << self
        # @param file [Hash] a `files:` entry of adapter.yml
        # @param templates [String] the templates/ directory of the adapter that lists it
        # @return [ManifestFile]
        def from(file, templates)
          new(
            path: file.fetch(:path),
            source: file.fetch(:source),
            force: file.fetch(:force),
            executable: file.fetch(:executable, false),
            templates: templates,
            needs: file.fetch(:needs, []),
          )
        end
      end

      # @param app [AppFiles]
      # @return [Gap, nil] the names the app's file lacks, when `init` keeps it because the app changed it
      def gap(app)
        return if needs.empty? || !changed_by?(app)

        missing = needs - Apply::RubyCode.names(app.read(path))
        Gap.new(path:, missing:) unless missing.empty?
      end

      # @return [Boolean] whether the gem owns the file, so `init` keeps it as the template is
      def convention?
        force == "convention"
      end

      # @param body [String] the app's file
      # @param vars [Hash] the app's template vars
      # @return [Boolean] whether `init` would leave the file as it is: a file the gem owns
      #   (`convention`) when it is the template as it is now; a file written once when it is the
      #   template as it is now, or any version but one an earlier aethorify (or another adapter) wrote
      #   and the app never changed
      def left_by_init?(body, vars)
        current = body == Apply::TemplateBody.read(template, vars:)
        return current if convention?

        current || !Apply::FileHistory.earlier?(path, body, vars:)
      end

      # @return [String] the template's absolute path
      def template
        File.join(templates, source)
      end

      # @param capability [String] the capability of the adapter that removes it
      # @return [Apply::FileHistory::Entry] the file as a copy another adapter removes while the app has
      #   it as this template, or an earlier version of it (Apply::FileHistory), wrote it
      def as_retired(capability)
        Apply::FileHistory::Entry.new(
          path:,
          status: "retired",
          capability:,
          force:,
          erb: source.end_with?(".erb"),
          versions: [File.read(template), *Apply::FileHistory.versions(path)].uniq,
        )
      end

      # @param body [String] the app's file
      # @param vars [Hash] the app's template vars
      # @return [Boolean] whether the app has the file as this template, or an earlier version of it,
      #   wrote it: the app never changed it
      def written?(body, vars)
        body == Apply::TemplateBody.read(template, vars:) || Apply::FileHistory.earlier?(path, body, vars:)
      end

      # @param app [AppFiles]
      # @return [Boolean] whether the app has the file and changed it: it is neither this template nor a
      #   version an earlier aethorify wrote
      def changed_by?(app)
        app.file?(path) && !written?(app.read(path), app.context.vars)
      end

      # @return [Apply::FileEntry]
      def entry
        Apply::FileEntry.new(
          relative_path: path,
          kind: :file,
          source: template,
          force_policy: force.to_sym,
        )
      end
    end

    # What an adapter adds to an app, from its adapter.yml: the capability it provides, its name,
    # its files (templates in templates/) and its gems by group. An adapter that `extends:` another of
    # the same capability starts from its files and gems and lists only what differs: a file of the
    # same app path replaces the parent's, `omit:` drops a file of the parent's, and its gems replace the
    # parent's group by group. Its `together:` groups (FileGroup) add to the parent's, without the files it
    # omits, and so do its `superseded:` groups (SupersededGroup).
    Manifest = Data.define(:capability, :name, :default, :dir, :files, :gems, :groups, :renamed, :superseded) do
      class << self
        # @param dir [String] the adapter's directory, with adapter.yml and templates/
        # @return [Manifest]
        def load(dir)
          document = YAML.safe_load_file(File.join(dir, "adapter.yml"), symbolize_names: true)
          own = of(document, dir)
          parent = document[:extends]
          parent ? own.extending(load(File.join(File.dirname(dir), parent)), Array(document[:omit])) : own
        end

        private

        def of(document, dir)
          templates = File.join(dir, "templates")
          new(
            capability: document.fetch(:capability),
            name: document.fetch(:adapter),
            default: document.fetch(:default, false),
            dir: dir,
            files: Array(document[:files]).map { |file| ManifestFile.from(file, templates) },
            gems: document.fetch(:gems, {}),
            **groups_of(document),
          )
        end

        # The files that go together: its own (`together:`), its own under the path they had before
        # (`renamed:`), and those of an earlier aethorify that its files replace (`superseded:`).
        def groups_of(document)
          {
            groups: Array(document[:together]).map { |paths| FileGroup.new(paths:) },
            renamed: document.fetch(:renamed, {}).to_h { |old, new| [old.to_s, new] },
            superseded: Array(document[:superseded]).map { |group| SupersededGroup.from(group) },
          }
        end
      end

      # @param parent [Manifest]
      # @param omit [Array<String>] the app paths of the parent's files this adapter does not write
      # @return [Manifest] this manifest on top of the parent's files and gems
      def extending(parent, omit = [])
        inherited = parent.files.reject { |file| omit.include?(file.path) }
        with(
          files: over(inherited),
          gems: parent.gems.merge(gems),
          groups: parent.groups.filter_map { |group| group.without(omit) } + groups,
          renamed: parent.renamed.merge(renamed),
          superseded: parent.superseded + superseded,
        )
      end

      # @param inherited [Array<ManifestFile>]
      # @return [Array<ManifestFile>] the inherited files, each replaced by this manifest's file of the same
      #   app path, then this manifest's other files
      def over(inherited)
        by_path = files.to_h { |own_file| [own_file.path, own_file] }
        replaced = inherited.map { |file| by_path.fetch(file.path, file) }
        replaced + (files - replaced)
      end

      # @return [String] e.g. `api_docs/rswag_scalar`
      def label
        "#{capability}/#{name}"
      end

      # @param kept [Array<String>] the app paths another adapter writes itself
      # @return [Array<Apply::FileHistory::Entry>] this manifest's other files as copies the other adapter
      #   removes while the app has them as this adapter's templates wrote them
      def leftover_entries(kept)
        files.reject { |file| kept.include?(file.path) }.map { |file| file.as_retired(capability) }
      end

      # @return [Array<Apply::FileEntry>] the files to write, each with its template
      def operations
        files.map(&:entry)
      end

      # @param app [AppFiles]
      # @return [Array<Hold, SupersededHold>] the groups of files `init` leaves alone because the app changed some
      #   of them: groups of its own files, and groups of files an earlier aethorify wrote that its files replace
      def holds(app)
        moved = changed_before_rename(app)
        groups.filter_map { |group| group.hold(files, app, moved) } + superseded_holds(app)
      end

      # @param app [AppFiles]
      # @return [Array<SupersededHold>] the groups of files an earlier aethorify wrote that `init` keeps, since the
      #   app changed one, instead of writing the files that replace them
      def superseded_holds(app)
        superseded.filter_map { |group| group.hold(app) }
      end

      # @param app [AppFiles]
      # @return [Array<Gap>] the files `init` keeps because the app changed them, which lack what the
      #   adapter's other files use
      def gaps(app)
        files.filter_map { |file| file.gap(app) }
      end

      # @param app [AppFiles]
      # @return [Hash{String => String}] the files the app has under the path an earlier aethorify wrote
      #   them at (`renamed:`) and changed, with the path they have now: they still belong to their group
      def changed_before_rename(app)
        renamed.select { |old, _new| app.changed_since_written?(old) }
      end

      # @param app [AppFiles]
      # @return [Array<Apply::FileHistory::Entry>] the copies `init` removes before it writes
      #   (Capabilities.leftovers). While it leaves a group alone, none of the other adapters of its capability:
      #   the files it keeps may be theirs, and still load theirs. Nor the file of a held group under the
      #   path it had before it was renamed, which the files it keeps still call, nor a file it keeps.
      def leftovers(app)
        held = holds(app)
        return Capabilities.leftovers(self) if held.empty?

        kept = kept_paths(held)
        Capabilities.retired_copies(self).reject { |entry| kept.include?(entry.path) }
      end

      # @param held [Array<Hold, SupersededHold>]
      # @return [Array<String>] the files the groups keep, and those of them under the path they had before
      def kept_paths(held)
        held.flat_map(&:paths).then { |kept| kept + renamed_before(kept) }
      end

      # @param paths [Array<String>]
      # @return [Array<String>] the paths an earlier aethorify wrote those files at (`renamed:`)
      def renamed_before(paths)
        renamed.filter_map { |old, new| old if paths.include?(new) }
      end

      # @param context [Apply::Context] the app
      # @param file_context [Apply::Context] the app, with the vars the templates render with
      # @return [Array<Apply::PathOutcome>] the copies it removes (#leftovers), then the files it writes
      #   (#updatable)
      def file_outcomes(context, file_context)
        app = AppFiles.new(file_context)
        Apply::LegacyCopies.remove(context, leftovers(app)) +
          Apply::Applicator.apply(file_context, updatable(app).map(&:entry)).outcomes
      end

      # @param app [AppFiles]
      # @return [Array<ManifestFile>] the files `init` may write: all but those of the groups it leaves alone, and
      #   those that replace a group it keeps
      def updatable(app)
        held = holds(app).flat_map(&:withheld)
        files.reject { |file| held.include?(file.path) }
      end

      # @param source [String] relative to the adapter's templates/
      # @return [String] the template's absolute path
      def template(source)
        File.join(dir, "templates", source)
      end

      # @return [Array<String>] the names of the gems it adds
      def gem_names
        gems_by_group.values.flatten(1).map(&:first)
      end

      # @return [Array<String>] the app paths of the files that must be executable
      def executables
        files.select(&:executable).map(&:path)
      end

      # @return [Hash{Symbol => Array<Array(String, String)>}] the gems to add, by Gemfile group
      def gems_by_group
        groups = gems.keys & Gemfile::Additions::GROUPS.keys
        groups.to_h { |group| [group, Gemfile::Catalog.lines({ gems: }, group)] }
      end

      # @param gemfile [String] the app's Gemfile
      # @return [Boolean] whether it declares every gem of the manifest
      def gems_declared?(gemfile)
        gems_by_group
          .values
          .flatten(1)
          .all? { |gem, _line| gemfile.match?(/^\s*gem\s+["']#{Regexp.escape(gem)}["']/) }
      end
    end

    # The files of one app, as an adapter reads and edits them: every write goes through the context,
    # so a dry run writes nothing.
    AppFiles = Data.define(:context) do
      # @return [String]
      def path(relative)
        File.join(context.root, relative)
      end

      # @return [Boolean]
      def file?(relative)
        File.file?(path(relative))
      end

      # @return [String]
      def read(relative)
        File.read(path(relative))
      end

      # @return [String] the file, or an empty one when the app has none
      def read_or_empty(relative)
        file?(relative) ? read(relative) : ""
      end

      # @param relative [String]
      # @param body [String]
      # @return [Apply::PathOutcome]
      def write(relative, body)
        Apply::BodyApply.call(context, relative, body)
      end

      # @param patch [#apply] takes and returns the file's body
      # @return [Apply::PathOutcome]
      def rewrite(relative, patch)
        write(relative, patch.apply(read(relative)))
      end

      # @param file [ManifestFile]
      # @return [Boolean] whether the app has the file as `init` would leave it (ManifestFile#left_by_init?)
      def current?(file)
        relative = file.path
        file?(relative) && file.left_by_init?(read(relative), context.vars)
      end

      # @param relative [String] a path an earlier aethorify wrote (FileHistory), current or retired
      # @return [Boolean] whether the app has the file and it is none of the versions it wrote
      def changed_since_written?(relative)
        entry = Apply::FileHistory.entry(relative)
        file?(relative) && !entry&.stale?(read(relative), context.vars)
      end

      # @param edits [Hash{String => #apply}] app files, each with its patch
      # @return [Array<Apply::PathOutcome>] one per file: rewritten, or skipped when the app has none
      def rewrite_all(edits)
        edits.map do |relative, patch|
          file?(relative) ? rewrite(relative, patch) : Apply::PathOutcome.skipped(relative)
        end
      end

      # @param relative [String]
      # @param patch [#apply]
      # @return [Boolean] whether the patch has nothing left to change in the file, or the app has none
      def patched?(relative, patch)
        return true unless file?(relative)

        body = read(relative)
        patch.apply(body) == body
      end

      # @param paths [Array<String>]
      # @return [void]
      def make_executable(paths)
        context.persist { paths.each { |relative| File.chmod(0o755, path(relative)) if file?(relative) } }
      end
    end

    # Base of every adapter: one tool that provides a capability (`quality/rspec_rubocop`,
    # `api_docs/rswag_scalar`...), applied to one app (its Apply::Context). Its adapter.yml lists the
    # files and gems it adds; `apply` removes the copies an earlier aethorify wrote that are now in the
    # gem (Apply::LegacyCopies), writes the files, adds the gems and runs the adapter's patches. The
    # hooks below do nothing by default, so an adapter overrides only what it needs. An adapter class
    # sets `MANIFEST = Manifest.load(__dir__)`.
    class Adapter
      include StandingHolds

      # The parts `aethor:endpoint` writes for this adapter (`:blueprint`, `:request_spec`...): the
      # generator runs the step of a part only when an active adapter lists it. See
      # Capabilities.endpoint_parts.
      ENDPOINT_PARTS = [].freeze

      # @param context [Apply::Context] the app, and whether the apply is a dry run
      def initialize(context)
        @context = context
        @app = AppFiles.new(context)
        @notes = []
      end

      # @return [Manifest]
      def manifest
        self.class::MANIFEST
      end

      # @return [String] e.g. `api_docs/rswag_scalar`
      def label
        manifest.label
      end

      # @return [Symbol, nil] why the adapter cannot apply to this app (e.g. :missing_gemfile)
      def ready_error
        :missing_gemfile if manifest.gems_by_group.any? && !app.file?(GEMFILE)
      end

      # @return [Hash{Symbol => String}] ready errors another capability removes when it applies first,
      #   with that capability: a dry run, which does not write it, then only warns
      def ready_after
        {}
      end

      # @return [Boolean] whether `init` would leave the app as it is: its files as `init` would leave them
      #   (AppFiles#current?), rendered with the vars the adapter's templates get (`file_context`); its
      #   patches with nothing left to change; and no copy an older aethorify wrote left to remove
      def present?
        files = AppFiles.new(file_context)
        manifest.updatable(files).all? { |file| files.current?(file) } &&
          patches.all? { |relative, patch| files.patched?(relative, patch) } &&
          !Apply::LegacyCopies.pending?(context.root, manifest.leftovers(files), vars: context.vars)
      end

      # Applies the adapter. When the app had another adapter of its capability (Switch), it also removes
      # that adapter's files, the gems only it added, and undoes its edits.
      #
      # @return [Apply::Report]
      def apply
        switch = Switch.for(self, context)
        @notes = switch.warnings
        outcomes = manifest.file_outcomes(context, file_context) +
          Array(gemfile_outcome(switch.gems)) +
          app.rewrite_all(patches) +
          app.rewrite_all(switch.reverts) +
          extra_outcomes
        app.make_executable(manifest.executables)
        Apply::Report.new(outcomes:)
      end

      # @param _report [Apply::Report] what the adapter did
      # @return [Array<String>] what `init` tells the operator after the adapter ran: by default, the edits
      #   of a replaced adapter that stay (Switch#warnings) and the groups of files it left alone
      #   (#standing_warnings). An adapter that adds its own calls super.
      def warnings(_report)
        Array(@notes) + standing_warnings
      end

      # @return [Hash{String => #apply}] app files the adapter edits when the app has them, each with
      #   the patch that takes and returns its body (and, to be undone when another adapter replaces it,
      #   `revert(body)`)
      def patches
        {}
      end

      private

      attr_reader :context, :app

      # The context the adapter's templates render with (e.g. extra vars).
      def file_context
        context
      end

      # @return [#apply, nil] a patch of the Gemfile, run before the adapter's gems are added
      def gemfile_patch
        nil
      end

      # @return [Array<Apply::PathOutcome>] what the adapter does besides files, gems and patches
      def extra_outcomes
        []
      end

      # @param removed [Array<String>] the gems of a replaced adapter to remove first
      def gemfile_outcome(removed)
        by_group = manifest.gems_by_group
        return if (by_group.empty? && removed.empty?) || !app.file?(GEMFILE)

        body = Gemfile::Removal.apply(gemfile_before_gems, removed)
        app.write(GEMFILE, Gemfile::Additions.apply(body, by_group))
      end

      def gemfile_before_gems
        body = app.read(GEMFILE)
        patch = gemfile_patch
        patch ? patch.apply(body) : body
      end
    end
  end
end
