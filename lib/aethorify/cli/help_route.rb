# frozen_string_literal: true

require "thor"
require_relative "help_word"

module Aethorify
  module CLI
    # Routes `COMMAND --help` and `GROUP COMMAND --help` to Thor's help command. `aethorify g
    # scaffold --help` is not routed: it is Rails' help for the generator.
    class HelpRoute
      GENERATE = %w[g generate].freeze

      # @param argv [Array<String>]
      # @param cli [Class, nil] the Thor class whose commands `COMMAND help` may name
      def initialize(argv, cli: nil)
        @argv = argv
        @cli = cli
      end

      # @return [Array<String>] the command line Thor should run
      def to_a
        word = @cli && HelpWord.new(@argv, @cli).route
        word || flag_route
      end

      private

      def flag_route
        return @argv unless routed?

        operands = @argv.reject { |arg| arg.start_with?("-") }
        operands.size > 1 ? [*operands[0...-1], "help", operands.last] : ["help", *operands]
      end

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
