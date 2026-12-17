# frozen_string_literal: true

require_relative "command_options"
require_relative "json_reporter"

module Aethorify
  module CLI
    # Console status lines for standardize outcomes.
    class Reporter
      class << self
        # @param io [IO]
        # @param options [CLI::CommandOptions]
        # @return [Reporter, JsonReporter] the one that prints what +options+ asks for
        def for(io:, options:)
          options.json? ? JsonReporter.new(io: io) : new(io: io, options: options)
        end
      end

      def initialize(io: $stdout, options: CLI::CommandOptions.defaults)
        @io = io
        @options = options
      end

      # @param message [String]
      def run(message)
        say("run", message)
      end

      # Per-adapter progress lines are only printed with `--verbose`.
      #
      # @param label [String] e.g. `api_docs/rswag_scalar`
      def capability_running(label)
        say_verbose_line("run", "Standardizing #{label}")
      end

      # @param label [String]
      def capability_running_forced(label)
        say_verbose_line("run", "Standardizing #{label} (force)")
      end

      # @param label [String]
      def capability_skipped(label)
        say_verbose_line("skip", "Skipping #{label} (already present)")
      end

      # @param report [Apply::Report]
      def report(report)
        report.outcomes.each { |outcome| outcome_line(outcome) }
      end

      # @param message [String]
      def warn(message)
        say("warn", message)
      end

      # @param message [String]
      def error(message)
        say("error", message)
      end

      # @param message [String]
      def ok(message)
        say("ok", message)
      end

      private

      def outcome_line(outcome)
        failure = outcome.failure_message
        return say("error", failure) if failure

        say_verbose(outcome)
      end

      def say_verbose(outcome)
        return unless @options.verbose?

        pair = outcome.verbose_message(**verbose_labels)
        say(*pair) if pair
      end

      # @return [Hash] how a changed and a removed file read, in a run or a dry run
      def verbose_labels
        return { changed_label: "Would update", removed_label: "Would remove" } if @options.dry_run?

        { changed_label: "Updated", removed_label: "Removed" }
      end

      def say_verbose_line(status, message)
        say(status, message) if @options.verbose?
      end

      def say(status, message)
        @io.puts(format("%<status>-6s %<message>s", status: status, message: message))
      end
    end
  end
end
