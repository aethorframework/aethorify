# frozen_string_literal: true

require_relative "../support/yaml_loader"
require_relative "domain_files"
require_relative "gem_catalog"
require_relative "operation"
require_relative "templates"

module Aethorify
  module Standardize
    # Loads the YAML contract for `aethorify init` domain flags and `aethorify init` scaffold files.
    class Contract
      PATH = File.join(Templates::ROOT, "contract.yml").freeze
      DOCUMENT = Aethorify::Support::YamlLoader.read(PATH).freeze
      FILE_DOMAINS = %i[hooks context docs deploy scaffold].freeze

      class << self
        # @param domain [Symbol] `:hooks`, `:context`, `:docs`, `:deploy`, or `:scaffold`
        # @return [Array<Operation>]
        def operations_for(domain)
          DomainFiles.operations(domain)
        end

        # @return [Array<Operation>]
        def operations
          operations_for(:hooks)
        end

        # @param domain [Symbol]
        # @return [Array<String>]
        def executables(domain = :hooks)
          DomainFiles.entries(domain).select { |entry| entry[:executable] }.map { |entry| entry.fetch(:path) }
        end

        # @return [Array<String>]
        def convention_paths
          hook_entries.select { |entry| entry[:force] == "convention" }.map { |entry| entry.fetch(:path) }
        end

        # @param group [Symbol]
        # @return [Array<Array(String, String)>] name + Gemfile line
        def gems(group)
          GemCatalog.lines(DOCUMENT.fetch(:hooks), group)
        end

        # @param group [Symbol] `:default` or `:development_test`
        # @return [Array<Array(String, String)>] name + Gemfile line
        def docs_gems(group)
          GemCatalog.lines(DOCUMENT.fetch(:docs), group)
        end

        # @param group [Symbol] `:development_test`
        # @return [Array<Array(String, String)>] name + Gemfile line
        def scaffold_gems(group)
          GemCatalog.lines(DOCUMENT.fetch(:scaffold), group)
        end

        # @param group [Symbol] `:default`
        # @return [Array<Array(String, String)>] name + Gemfile line
        def context_gems(group)
          GemCatalog.lines(DOCUMENT.fetch(:context), group)
        end

        # @return [String]
        def pin
          ruby.fetch(:pin)
        end

        # @return [String]
        def mise
          ruby.fetch(:mise)
        end

        # @return [String]
        def mise_source
          ruby.fetch(:mise_source)
        end

        # @return [String]
        def gemfile
          ruby.fetch(:gemfile)
        end

        # @return [Array<String>]
        def dockerfiles
          Array(ruby.fetch(:dockerfiles))
        end

        private

        def ruby
          DOCUMENT.fetch(:ruby)
        end

        def hook_entries
          DomainFiles.entries(:hooks)
        end
      end
    end
  end
end
