# frozen_string_literal: true

require_relative "../support/process_runner"
require_relative "spinner"

module Aethorify
  module CLI
    # Runs the external tools of a command: it streams what they print with `--verbose`, and
    # otherwise keeps their output unless they fail.
    class ToolRunner
      # @param io [IO] where the output of a failed tool goes
      # @param output [Symbol] +:stream+ to show what the tools print, +:quiet+ to keep it
      def initialize(io: $stdout, output: :quiet)
        @io = io
        @output = output
      end

      # @return [Boolean] whether the tool succeeded
      def run(*command, chdir: nil)
        return Support::ProcessRunner.stream(*command, chdir: chdir) == true if @output == :stream

        result = capture(command, chdir)
        success = result.success
        @io.puts(result.failure_detail) unless success
        success
      end

      # @return [Array<String>] +flags+ when the tools run quietly, no flags otherwise
      def quiet(*flags)
        @output == :stream ? [] : flags
      end

      private

      # Shows that a quiet tool is still running.
      def capture(command, chdir)
        spinner = CLI::Spinner.new(@io)
        Support::ProcessRunner.capture(*command, chdir: chdir) { spinner.tick }
      ensure
        spinner&.finish
      end
    end
  end
end
