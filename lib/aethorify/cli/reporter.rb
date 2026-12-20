# frozen_string_literal: true

require_relative "command_options"
require_relative "json_reporter"
require_relative "console_shell"
require_relative "no_holds"

module Aethorify
  module CLI
    # Console status lines for standardize outcomes, in the layout of every Aethor tool ({AethorKit::Report::Writer}):
    # the status word right-aligned in a column of twelve, then the message. On a color terminal the word takes
    # the palette of the brand; anywhere else the line is plain text.
    class Reporter
      include NoHolds

      # The Thor color name each status word is shown in (the kit maps it to the palette).
      COLORS = {
        "ok" => :green,
        "warn" => :yellow,
        "error" => :red,
        "run" => :cyan,
        "skip" => :white,
      }.freeze

      class << self
        # @param io [IO]
        # @param options [CLI::CommandOptions]
        # @return [Reporter, JsonReporter] the one that prints what +options+ asks for
        def for(io:, options:)
          options.json? ? JsonReporter.new(io: io) : new(io: io, options: options)
        end
      end

      def initialize(io: $stdout, options: CLI::CommandOptions.defaults)
        @writer = AethorKit::Report::Writer.new(ConsoleShell.new(io))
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
        @writer.status(status, message, COLORS.fetch(status))
      end
    end
  end
end
