# frozen_string_literal: true

require "yaml"

require_relative "../apply/applicator"
require_relative "../apply/body_apply"
require_relative "../apply/file_entry"
require_relative "../apply/file_history"
require_relative "../apply/legacy_copies"
require_relative "../apply/path_outcome"
require_relative "../apply/report"
require_relative "../apply/template_body"
require_relative "../gemfile/additions"
require_relative "../gemfile/catalog"

module Aethorify
  module Capabilities
    GEMFILE = "Gemfile"

    # One file of a manifest: its app path, its template (relative to the adapter's templates/), when
    # `init` may write it (`convention` always, `skip_existing` once) and whether it is executable.
    ManifestFile = Data.define(:path, :source, :force, :executable) do
      class << self
        # @param file [Hash] a `files:` entry of adapter.yml
        # @return [ManifestFile]
        def from(file)
          new(
            path: file.fetch(:path),
            source: file.fetch(:source),
            force: file.fetch(:force),
            executable: file.fetch(:executable, false),
          )
        end
      end

      # @return [Boolean] whether the gem owns the file, so `init` keeps it as the template is
      def convention?
        force == "convention"
      end

      # @param body [String] the app's file
      # @param templates [String] the adapter's templates/ directory
      # @param vars [Hash] the app's template vars
      # @return [Boolean] whether `init` would leave the file as it is: a file the gem owns
      #   (`convention`) when it is the template as it is now; a file written once in any version but
      #   one an earlier aethorify wrote and the app never changed
      def left_by_init?(body, templates, vars)
        return body == Apply::TemplateBody.read(File.join(templates, source), vars:) if convention?

        !Apply::FileHistory.earlier?(path, body, vars:)
      end

      # @param templates [String] the adapter's templates/ directory
      # @return [Apply::FileEntry]
      def entry(templates)
        Apply::FileEntry.new(
          relative_path: path,
          kind: :file,
          source: File.join(templates, source),
          force_policy: force.to_sym,
        )
      end
    end

    # What an adapter adds to an app, from its adapter.yml: the capability it provides, its name,
    # its files (templates in templates/) and its gems by group.
    Manifest = Data.define(:capability, :name, :dir, :files, :gems) do
      class << self
        # @param dir [String] the adapter's directory, with adapter.yml and templates/
        # @return [Manifest]
        def load(dir)
          document = YAML.safe_load_file(File.join(dir, "adapter.yml"), symbolize_names: true)
          new(
            capability: document.fetch(:capability),
            name: document.fetch(:adapter),
            dir: dir,
            files: Array(document[:files]).map { |file| ManifestFile.from(file) },
            gems: document.fetch(:gems, {}),
          )
        end
      end

      # @return [String] e.g. `api_docs/rswag_rapidoc`
      def label
        "#{capability}/#{name}"
      end

      # @return [Array<Apply::FileEntry>] the files to write, each with its template
      def operations
        files.map { |file| file.entry(template("")) }
      end

      # @param source [String] relative to the adapter's templates/
      # @return [String] the template's absolute path
      def template(source)
        File.join(dir, "templates", source)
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
      # @param templates [String] the adapter's templates/ directory
      # @return [Boolean] whether the app has the file as `init` would leave it (ManifestFile#left_by_init?)
      def current?(file, templates)
        relative = file.path
        file?(relative) && file.left_by_init?(read(relative), templates, context.vars)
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
    # `api_docs/rswag_rapidoc`...), applied to one app (its Apply::Context). Its adapter.yml lists the
    # files and gems it adds; `apply` removes the copies an earlier aethorify wrote that are now in the
    # gem (Apply::LegacyCopies), writes the files, adds the gems and runs the adapter's patches. The
    # hooks below do nothing by default, so an adapter overrides only what it needs. An adapter class
    # sets `MANIFEST = Manifest.load(__dir__)`.
    class Adapter
      # The parts `aethor:endpoint` writes for this adapter (`:blueprint`, `:request_spec`...): the
      # generator runs the step of a part only when an active adapter lists it. See
      # Capabilities.endpoint_parts.
      ENDPOINT_PARTS = [].freeze

      # @param context [Apply::Context] the app, and whether the apply is a dry run
      def initialize(context)
        @context = context
        @app = AppFiles.new(context)
      end

      # @return [Manifest]
      def manifest
        self.class::MANIFEST
      end

      # @return [String] e.g. `api_docs/rswag_rapidoc`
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
        templates = manifest.template("")
        manifest.files.all? { |file| files.current?(file, templates) } &&
          patches.all? { |relative, patch| files.patched?(relative, patch) } &&
          !Apply::LegacyCopies.pending?(context.root, manifest.capability, vars: context.vars)
      end

      # @return [Apply::Report]
      def apply
        legacy = Apply::LegacyCopies.remove(context, manifest.capability)
        files = Apply::Applicator.apply(file_context, manifest.operations).outcomes
        outcomes = legacy + files + Array(gemfile_outcome) + patch_outcomes + extra_outcomes
        app.make_executable(manifest.executables)
        Apply::Report.new(outcomes:)
      end

      # @param _report [Apply::Report] what the adapter did
      # @return [Array<String>] what `init` tells the operator after the adapter ran
      def warnings(_report)
        []
      end

      private

      attr_reader :context, :app

      # The context the adapter's templates render with (e.g. extra vars).
      def file_context
        context
      end

      # @return [Hash{String => #apply}] app files the adapter edits when the app has them, each with
      #   the patch that takes and returns its body
      def patches
        {}
      end

      # @return [#apply, nil] a patch of the Gemfile, run before the adapter's gems are added
      def gemfile_patch
        nil
      end

      # @return [Array<Apply::PathOutcome>] what the adapter does besides files, gems and patches
      def extra_outcomes
        []
      end

      def gemfile_outcome
        by_group = manifest.gems_by_group
        return if by_group.empty?

        app.write(GEMFILE, Gemfile::Additions.apply(gemfile_before_gems, by_group))
      end

      def gemfile_before_gems
        body = app.read(GEMFILE)
        patch = gemfile_patch
        patch ? patch.apply(body) : body
      end

      def patch_outcomes
        files = app
        patches.map do |relative, patch|
          files.file?(relative) ? files.rewrite(relative, patch) : Apply::PathOutcome.skipped(relative)
        end
      end
    end
  end
end
