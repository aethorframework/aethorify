# frozen_string_literal: true

require_relative "insert"

module Aethorify
  module Gemfile
    # Adds gems to a Gemfile, each in its group and sorted among the gems there. A gem the Gemfile
    # already declares, with any version, is left as it is.
    module Additions
      # How each group of a contract reads in a Gemfile: `default` is the section outside any group.
      GROUPS = {
        default: nil,
        development_test: %i[development test],
        development: %i[development],
        test: %i[test],
      }.freeze

      module_function

      # @param body [String] the Gemfile
      # @param by_group [Hash{Symbol => Array<Array(String, String)>}] group to name + Gemfile line
      # @return [String]
      def apply(body, by_group)
        by_group.reduce(body) { |text, (group, entries)| add(text, group, entries) }
      end

      def add(body, group, entries)
        missing = entries.reject { |name, _line| declared?(body, name) }
        missing.empty? ? body : insert(body, GROUPS.fetch(group), missing)
      end
      private_class_method :add

      def insert(body, symbols, missing)
        symbols ? Insert.into_group(body, symbols, missing) : Insert.into_default(body, missing)
      end
      private_class_method :insert

      def declared?(body, name)
        body.match?(/^\s*gem\s+["']#{Regexp.escape(name)}["']/)
      end
      private_class_method :declared?
    end
  end
end
