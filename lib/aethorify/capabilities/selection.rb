# frozen_string_literal: true

require "yaml"

require_relative "../../aethorify"

module Aethorify
  module Capabilities
    # Raised when `.aethorify.yml` names a capability or an adapter that does not exist.
    class Error < Aethorify::Error
    end

    # The adapter of each capability for one app: the one its `.aethorify.yml` chooses, else the
    # capability's default (the adapter whose adapter.yml says `default: true`, or its only adapter).
    #
    #   # .aethorify.yml
    #   adapters:
    #     api_docs: rswag_rapidoc
    class Selection
      FILE = ".aethorify.yml"

      # @param adapters [Array<Class>] every adapter class, grouped by capability in `init` order
      # @param root [String, nil] the app; without one, the defaults
      def initialize(adapters, root)
        @by_capability = adapters.group_by { |adapter| adapter::MANIFEST.capability }
        @chosen = Choices.read(root)
      end

      # @return [Array<Class>] the adapter class of each capability, in the order `init` applies them
      # @raise [Error] when `.aethorify.yml` names a capability or an adapter that does not exist
      def classes
        unknown = @chosen.keys - @by_capability.keys
        raise Error, "#{FILE}: unknown capability #{unknown.join(", ")}" if unknown.any?

        @by_capability.map { |capability, options| pick(capability, options) }
      end

      private

      def pick(capability, options)
        name = @chosen.fetch(capability) { return Selection.default_of(options) }
        options.find { |adapter| adapter::MANIFEST.name == name } ||
          raise(Error, Selection.unknown_adapter(capability, name, options))
      end

      class << self
        # @return [String] the message for an adapter the capability does not have
        def unknown_adapter(capability, name, options)
          names = options.map { |adapter| adapter::MANIFEST.name }.join(", ")
          "#{FILE}: no adapter #{name} for #{capability} (adapters: #{names})"
        end

        # @param options [Array<Class>] the adapters of one capability
        # @return [Class] the one marked `default: true`, or the first
        def default_of(options)
          options.find { |adapter| adapter::MANIFEST.default } || options.first
        end
      end

      # The `adapters:` section of an app's `.aethorify.yml`, by capability.
      module Choices
        module_function

        # @param root [String, nil]
        # @return [Hash{String => String}] the adapter name chosen for each capability it names
        def read(root)
          path = root && File.join(root, FILE)
          return {} unless path && File.file?(path)

          section(load(path)).to_h { |capability, name| [capability.to_s, name.to_s] }
        end

        def load(path)
          YAML.safe_load_file(path)
        rescue Psych::SyntaxError => error
          raise Error, "#{FILE}: #{error.message}"
        end

        def section(document)
          adapters = document.is_a?(Hash) ? document.fetch("adapters", {}) : {}
          return adapters if adapters.is_a?(Hash)

          raise Error, "#{FILE}: adapters must map each capability to an adapter name"
        end
      end
    end
  end
end
