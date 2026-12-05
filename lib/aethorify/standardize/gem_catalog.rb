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
