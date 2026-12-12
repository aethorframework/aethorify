# frozen_string_literal: true

require_relative "../support/yaml_loader"
require_relative "domain_files"
require_relative "../gemfile/additions"
require_relative "../gemfile/catalog"
require_relative "../apply/file_entry"
require_relative "../apply/templates"

module Aethorify
  module Standardize
    # Loads the YAML contract for `aethorify init` domain flags and `aethorify init` scaffold files.
    class Contract
      PATH = File.join(Apply::Templates::ROOT, "contract.yml").freeze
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

        # @param domain [Symbol]
        # @return [Hash{Symbol => Array<Array(String, String)>}] each Gemfile group the domain adds gems to, with
        #   their names and Gemfile lines, in the order of contract.yml
        def gems_for(domain)
          facet = DOCUMENT.fetch(domain)
          groups = facet.fetch(:gems, {}).keys & Gemfile::Additions::GROUPS.keys
          groups.to_h { |group| [group, Gemfile::Catalog.lines(facet, group)] }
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
