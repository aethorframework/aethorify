# frozen_string_literal: true

require "digest"
require "yaml"

require_relative "ruby_code"
require_relative "template_body"

module Aethorify
  module Apply
    # Every version of the app files an earlier aethorify wrote, by app path (file_history.yml, written
    # by dev/file_history.rb from the git history), and what `init` does with them:
    #
    # - a `current` file is still written once (skip_existing): when the app's file is one of its
    #   versions, the app never changed it, and it gets the current template. So it does when the file is
    #   the one the installer of another gem wrote (`upstream`, such as `rails g rspec:install`), which an
    #   app may have before it runs `init`;
    # - a `retired` file is no longer written, because it moved into the gem: LegacyCopies removes it
    #   when it is one of its versions, or always when the gem owned it (`convention`).
    #
    # Versions of ERB templates are rendered with the app's vars before they are compared. A retired file whose
    # versions are large (a viewer's bundle) has their SHA-256 (`digests`) instead.
    module FileHistory
      FILE = File.expand_path("file_history.yml", __dir__)

      # One app file and the versions an earlier aethorify wrote (or their SHA-256), with the code (RubyCode) of
      # each version an installer of another gem wrote.
      Entry = Data.define(:path, :status, :capability, :force, :erb, :versions, :digests, :upstream) do
        # @param force [String, nil]
        # @param versions [Array<String>]
        # @param digests [Array<String>] the SHA-256 of each version, for a file whose versions are not kept
        # @param upstream [Array<Array>] the code of each version an installer wrote
        def initialize(force: nil, versions: [], digests: [], upstream: [], **)
          super
        end

        # @return [Boolean]
        def retired?
          status == "retired"
        end

        # @return [Boolean] whether the gem owned the file, so it goes whatever its content
        def convention?
          force == "convention"
        end

        # An earlier aethorify's version is compared byte by byte (a binary one, a font, is kept as binary
        # in file_history.yml); an installer's by its code, since the app may have reformatted it.
        #
        # @param body [String] the app's file
        # @param vars [Hash] the app's template vars
        # @return [Boolean] whether `init` may replace or remove the file: the gem owned it, or it is one
        #   of the versions an earlier aethorify or an installer wrote, so the app never changed it
        def stale?(body, vars)
          bytes = body.b
          convention? ||
            versions.any? { |template| rendered(template, vars)&.b == bytes } ||
            digested?(bytes) || installed?(body)
        end

        private

        def digested?(bytes)
          digests.any? && digests.include?(Digest::SHA256.hexdigest(bytes))
        end

        def installed?(body)
          upstream.any? && upstream.include?(RubyCode.of(body))
        end

        # An earlier template may read a var the current ones no longer pass: it does not match.
        def rendered(template, vars)
          erb ? TemplateBody.render_erb(template, vars) : template
        rescue NameError
          nil
        end
      end

      ENTRIES = YAML.safe_load_file(FILE).to_h do |path, entry|
        fields = entry.slice("status", "capability", "force", "erb", "versions", "digests").transform_keys(&:to_sym)
        upstream = Array(entry.dig("upstream", "versions")).map { |body| RubyCode.of(body) }
        [path, Entry.new(path:, upstream:, **fields)]
      end.freeze

      module_function

      # @param path [String] app path, e.g. `spec/swagger_helper.rb`
      # @param body [String, nil] the app's file
      # @param vars [Hash]
      # @return [Boolean] whether a file `init` still writes once is a version the app never changed
      #   (current entries are never `convention`, so stale means written by an earlier aethorify or an
      #   installer)
      def earlier?(path, body, vars:)
        return false unless body

        entry = ENTRIES.fetch(path) { return false }
        !entry.retired? && entry.stale?(body, vars)
      end

      # @param path [String] app path, current or retired
      # @return [Entry, nil] what earlier aethorify versions wrote at the path
      def entry(path)
        ENTRIES[path]
      end

      # @param path [String] app path
      # @return [Array<String>] the versions an earlier aethorify wrote of the file, none when unknown
      def versions(path)
        ENTRIES.fetch(path) { return [] }.versions
      end

      # @param capability [String] the capability whose adapter removes them, e.g. `api`
      # @return [Array<Entry>] the retired files of the capability
      def retired(capability)
        ENTRIES.values.select { |entry| entry.retired? && entry.capability == capability }
      end
    end
  end
end
