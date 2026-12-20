# frozen_string_literal: true

require "yaml"

require_relative "template_body"

module Aethorify
  module Apply
    # Every version of the app files an earlier aethorify wrote, by app path (file_history.yml, written
    # by dev/file_history.rb from the git history), and what `init` does with them:
    #
    # - a `current` file is still written once (skip_existing): when the app's file is one of its
    #   versions, the app never changed it, and it gets the current template;
    # - a `retired` file is no longer written, because it moved into the gem: LegacyCopies removes it
    #   when it is one of its versions, or always when the gem owned it (`convention`).
    #
    # Versions of ERB templates are rendered with the app's vars before they are compared.
    module FileHistory
      FILE = File.expand_path("file_history.yml", __dir__)

      # One app file and the versions an earlier aethorify wrote.
      Entry = Data.define(:path, :status, :capability, :force, :erb, :versions) do
        # @return [Boolean]
        def retired?
          status == "retired"
        end

        # @return [Boolean] whether the gem owned the file, so it goes whatever its content
        def convention?
          force == "convention"
        end

        # Compared byte by byte: a binary version (a font) is kept as binary in file_history.yml.
        #
        # @param body [String] the app's file
        # @param vars [Hash] the app's template vars
        # @return [Boolean] whether `init` may replace or remove the file: the gem owned it, or it is one
        #   of the versions an earlier aethorify wrote, so the app never changed it
        def stale?(body, vars)
          bytes = body.b
          convention? || versions.any? { |template| rendered(template, vars)&.b == bytes }
        end

        private

        # An earlier template may read a var the current ones no longer pass: it does not match.
        def rendered(template, vars)
          erb ? TemplateBody.render_erb(template, vars) : template
        rescue NameError
          nil
        end
      end

      DEFAULTS = { force: nil }.freeze
      ENTRIES = YAML.safe_load_file(FILE).to_h do |path, entry|
        fields = entry.slice("status", "capability", "force", "erb", "versions").transform_keys(&:to_sym)
        [path, Entry.new(path:, **DEFAULTS.merge(fields))]
      end.freeze

      module_function

      # @param path [String] app path, e.g. `spec/swagger_helper.rb`
      # @param body [String, nil] the app's file
      # @param vars [Hash]
      # @return [Boolean] whether a file `init` still writes once is a version the app never changed
      #   (current entries are never `convention`, so stale means written by an earlier aethorify)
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
