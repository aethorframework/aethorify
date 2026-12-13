# frozen_string_literal: true

require "thor"

module Aethorify
  module CLI
    # Routes `COMMAND --help` and `GROUP COMMAND --help` to Thor's help command. `aethorify g
    # scaffold --help` is not routed: it is Rails' help for the generator.
    class HelpRoute
      GENERATE = %w[g generate].freeze

      # @param argv [Array<String>]
      def initialize(argv)
        @argv = argv
      end

      # @return [Array<String>] the command line Thor should run
      def to_a
        return @argv unless routed?

        operands = @argv.reject { |arg| arg.start_with?("-") }
        operands.size > 1 ? [*operands[0...-1], "help", operands.last] : ["help", *operands]
      end

      private

      def routed?
        help_flag? && !generator_help?
      end

      def help_flag?
        @argv.intersect?(Thor::HELP_MAPPINGS) && !Thor::HELP_MAPPINGS.include?(@argv.first)
      end

      def generator_help?
        GENERATE.include?(@argv.first) && @argv.drop(1).any? { |arg| !arg.start_with?("-") }
      end
    end
  end
end
