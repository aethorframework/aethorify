# frozen_string_literal: true

require "date"

# Maintainer tools of this checkout (`dev/`): not part of the gem.
module Dev
  # Maintainer helper (`bin/bump`): bump VERSION, fold CHANGELOG [Unreleased], refresh README pins and the
  # Gemfile.lock entry of the gem. The same file serves every Aethor gem: the gem name and the path of the
  # version file come from the gemspec in the root. What happens after the bump (a pull request, a tag) is
  # said by each `bin/bump`.
  class Bump
    # Raised when the target version is invalid.
    class Error < StandardError
    end

    UNRELEASED_HEADER = /^## \[Unreleased\]\s*$/
    VERSION_HEADER = /^## \[\d+\.\d+\.\d+\].*$/
    VERSION_LINE = /VERSION = "[^"]+"/

    # from/to pair for a single bump write.
    Pair = Data.define(:from, :to) do
      def lock_gsub(body, gem_name)
        body.gsub("#{gem_name} (#{from})", "#{gem_name} (#{to})")
      end

      def increasing?
        Gem::Version.new(to) > Gem::Version.new(from)
      end

      def readme_gsub(body)
        body.gsub("~> #{from}", "~> #{to}").gsub("tag: \"v#{from}\"", "tag: \"v#{to}\"")
      end

      def sync_lockfile(path, root, gem_name)
        before = File.read(path)
        after = lock_gsub(before, gem_name)
        return if after == before

        File.write(path, after)
        path.delete_prefix("#{root}/")
      end
    end

    class << self
      def call(target, **init_args)
        new(**init_args).call(target)
      end
    end

    def initialize(root: Dir.pwd, date: Date.today)
      @files = Files.new(File.expand_path(root), date)
    end

    # @param target [String] semver (`0.2.0`) or `patch` / `minor` / `major`
    # @return [Hash] `:from`, `:to`, `:paths`
    def call(target)
      pair = resolve_pair(target)
      paths = @files.write_all(pair)
      { from: pair.from, to: pair.to, paths: paths }
    end

    private

    def resolve_pair(target)
      from = @files.current_version
      to = Target.resolve(target, from)
      pair = Pair.new(from:, to:)
      raise Error, "version #{to} must be greater than #{from}" unless pair.increasing?

      pair
    end

    # Resolves patch/minor/major or explicit semver targets.
    module Target
      LEVEL_BUMPS = {
        "major" => ->(major, _minor, _patch) { "#{major + 1}.0.0" },
        "minor" => ->(major, minor, _patch) { "#{major}.#{minor + 1}.0" },
        "patch" => ->(major, minor, patch) { "#{major}.#{minor}.#{patch + 1}" }
      }.freeze
      SEMVER = /\A\d+\.\d+\.\d+\z/

      module_function

      def resolve(target, from)
        text = target.to_s
        return bump_semver(from, text) if LEVEL_BUMPS.key?(text)
        return text if text.match?(SEMVER)

        raise Error, "expected semver (X.Y.Z) or patch|minor|major, got #{target.inspect}"
      end

      def bump_semver(version, level)
        major, minor, patch = version.split(".").map(&:to_i)
        LEVEL_BUMPS.fetch(level).call(major, minor, patch)
      end
    end

    # Folds [Unreleased] notes into a dated version section.
    module Changelog
      module_function

      # @return [String] the changelog with the [Unreleased] notes under the new version, ending in
      #   exactly one newline
      def render(body, to:, date:)
        notes_body, remainder = parts(body)
        rendered = <<~CHANGELOG.gsub(/\n{3,}/, "\n\n")
          ## [Unreleased]

          ## [#{to}] - #{date.iso8601}

          #{notes_body}

          #{remainder}
        CHANGELOG
        "#{rendered.rstrip}\n"
      end

      def parts(body)
        stripped = extract_unreleased(body).strip
        notes_body = stripped.empty? ? "- _(add release notes before tagging)_" : stripped
        [notes_body, strip_unreleased(body).sub(/\A\n+/, "")]
      end
      private_class_method :parts

      def extract_unreleased(body)
        return "" unless body.match?(UNRELEASED_HEADER)

        after = body.split(UNRELEASED_HEADER, 2)[1]
        index = after.index(VERSION_HEADER)
        index ? after[0...index] : after
      end
      private_class_method :extract_unreleased

      def strip_unreleased(body)
        return body unless body.match?(UNRELEASED_HEADER)

        after = body.split(UNRELEASED_HEADER, 2)[1]
        index = after.index(VERSION_HEADER)
        index ? after[index..] : ""
      end
      private_class_method :strip_unreleased
    end

    # VERSION / CHANGELOG / README / Gemfile.lock writers for a bump.
    class Files
      def initialize(root, date)
        @root = root
        @date = date
      end

      attr_reader :root

      def current_version
        match = File.read(version_path).match(/VERSION = "([^"]+)"/)
        raise Error, "could not parse VERSION in #{version_path}" unless match

        match[1]
      end

      def write_all(pair)
        to = pair.to
        paths = [write_version(to), write_changelog(to), write_readme(pair)].compact
        lock = sync_gemfile_lock(pair)
        paths << lock if lock
        paths
      end

      private

      def write_version(to)
        body = File.read(version_path).sub(VERSION_LINE, "VERSION = \"#{to}\"")
        File.write(version_path, body)
        relative(version_path)
      end

      def write_changelog(to)
        body = Changelog.render(File.read(changelog_path), to:, date: @date)
        File.write(changelog_path, body)
        relative(changelog_path)
      end

      def write_readme(pair)
        return unless File.file?(readme_path)

        File.write(readme_path, pair.readme_gsub(File.read(readme_path)))
        relative(readme_path)
      end

      def sync_gemfile_lock(pair)
        path = File.join(@root, "Gemfile.lock")
        return unless File.file?(path)

        pair.sync_lockfile(path, @root, gem_name)
      end

      # @return [String] the name in the gemspec of the checkout
      def gem_name
        @gem_name ||= gemspec_text[/^\s*spec\.name\s*=\s*"([^"]+)"/, 1] ||
          raise(Error, "no gem name in #{gemspec_path}")
      end

      # The version file the gemspec requires (`require_relative "lib/aethor_kit/version"`).
      def version_path
        @version_path ||= begin
          relative_path = gemspec_text[/require_relative\s+"(lib\/[^"]*version)"/, 1]
          raise Error, "no version file required in #{gemspec_path}" unless relative_path

          File.join(@root, "#{relative_path}.rb")
        end
      end

      def gemspec_path
        @gemspec_path ||= Dir.glob(File.join(@root, "*.gemspec")).min || raise(Error, "no gemspec in #{@root}")
      end

      def gemspec_text = File.read(gemspec_path)

      def changelog_path = File.join(@root, "CHANGELOG.md")

      def readme_path = File.join(@root, "README.md")

      def relative(path) = path.delete_prefix("#{@root}/")
    end
  end
end
