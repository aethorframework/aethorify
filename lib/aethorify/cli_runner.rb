# frozen_string_literal: true

require "thor"
require_relative "help_route"

module Aethorify
  # Class-level entry point of {CLI}: runs a command line and returns the exit status.
  module CliRunner
    HELP_WORDS = [*Thor::HELP_MAPPINGS, "help"].freeze

    # The command line of a call: whether it asks for the top-level help.
    HelpRequest = Data.define(:argv) do
      def top_level?
        argv.empty? || (argv.one? && HELP_WORDS.include?(argv.first))
      end
    end

    # @param argv [Array<String>]
    # @return [Integer] process exit status
    def run(argv)
      return print_help if HelpRequest.new(argv).top_level?

      execute(argv)
    end

    private

    def execute(argv)
      run_thor(argv)
    rescue *self::COMMAND_ERRORS => error
      report_failure(error)
    end

    def run_thor(argv)
      start(HelpRoute.new(argv).to_a)
      0
    rescue SystemExit => error
      error.status
    end

    def report_failure(error)
      warn "error  #{error.message}"
      1
    end

    def print_help
      $stdout.puts(self::HelpText.new(self).to_s)
      0
    end
  end
end
