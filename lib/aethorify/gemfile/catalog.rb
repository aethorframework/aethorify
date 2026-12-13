# frozen_string_literal: true

module Aethorify
  module Gemfile
    # Builds Gemfile lines from the gems of an adapter manifest (adapter.yml).
    module Catalog
      module_function

      # @param facet [Hash] a manifest, with `:gems`
      # @param group [Symbol]
      # @return [Array<Array(String, String)>] name + Gemfile line
      def lines(facet, group)
        Array(facet.dig(:gems, group)).map { |gem| [gem.fetch(:name), gem_line(gem)] }
      end

      # @param gem_sets [Array<Hash{Symbol => Array<Hash>}>] the gems of each manifest, by group
      # @return [Hash{String => String, nil}] every gem of the sets, with its constraint (nil when it has
      #   none)
      def constraints(gem_sets)
        gem_sets
          .flat_map { |gems| gems.values.flatten }
          .to_h { |gem| [gem.fetch(:name), gem[:constraint]] }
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
