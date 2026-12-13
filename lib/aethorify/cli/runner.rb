# frozen_string_literal: true

require "thor"
require_relative "help_route"
require_relative "../version"

module Aethorify
  module CLI
    # Class-level entry point of {App}: runs a command line and returns the exit status.
    module Runner
      HELP_WORDS = [*Thor::HELP_MAPPINGS, "help"].freeze
      # `aethorify -v` and `aethorify --version`. After a command, `-v` is `--verbose`.
      VERSION_FLAGS = %w[-v --version].freeze

      # The command line of a call: whether it asks for the top-level help or the version.
      HelpRequest = Data.define(:argv) do
        def top_level?
          argv.empty? || alone?(HELP_WORDS)
        end

        def version?
          alone?(VERSION_FLAGS)
        end

        private

        def alone?(words)
          argv.one? && words.include?(argv.first)
        end
      end

      # @param argv [Array<String>]
      # @return [Integer] process exit status
      def run(argv)
        request = HelpRequest.new(argv)
        return reply(request) if request.top_level? || request.version?

        execute(argv)
      end

      private

      def execute(argv)
        run_thor(argv)
      rescue *self::COMMAND_ERRORS => error
        report_failure(error)
      end

      def run_thor(argv)
        start(CLI::HelpRoute.new(argv).to_a)
        0
      rescue SystemExit => error
        error.status
      end

      def report_failure(error)
        warn "error  #{error.message}"
        1
      end

      # Prints the version or the top-level help.
      def reply(request)
        $stdout.puts(request.version? ? VERSION : HelpText.new(self).to_s)
        0
      end
    end
  end
end
