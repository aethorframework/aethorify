# frozen_string_literal: true

module Aethorify
  module Standardize
    # Builds Gemfile lines from contract.yml gem hashes.
    module GemCatalog
      module_function

      # @param facet [Hash] a contract section that contains `:gems`
      # @param group [Symbol]
      # @return [Array<Array(String, String)>] name + Gemfile line
      def lines(facet, group)
        Array(facet.dig(:gems, group)).map { |gem| [gem.fetch(:name), gem_line(gem)] }
      end

      # @param document [Hash] the contract: domains whose `:gems` map groups to gem hashes
      # @return [Hash{String => String, nil}] every gem the contract adds, with its constraint (nil
      #   when it has none), in all its domains and groups
      def constraints(document)
        document.values.flat_map { |facet| facet_gems(facet) }.to_h { |gem| [gem.fetch(:name), gem[:constraint]] }
      end

      def facet_gems(facet)
        gems = facet.is_a?(Hash) ? facet[:gems] : nil
        gems.is_a?(Hash) ? gems.values.flatten : []
      end
      private_class_method :facet_gems

      def gem_line(gem)
        %(gem "#{gem.fetch(:name)}") + suffix_for(gem)
      end
      private_class_method :gem_line

      def suffix_for(gem)
        bits = []
        constraint = gem[:constraint]
        bits << %(, "#{constraint}") if constraint
        bits << ", require: false" if gem[:require] == false
        bits.join
      end
      private_class_method :suffix_for
    end
  end
end
