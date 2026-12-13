# frozen_string_literal: true

require_relative "../version"

module Aethorify
  # The `aethorify` command (see cli.rb).
  module CLI
    # Renders the top-level `--help` from the Thor command definitions.
    class HelpText
      COMMAND_WIDTH = 14
      EXTRA_OPTIONS = [
        ["-h, --help", "Show this help."],
        ["-v, --version", "Print the gem version (alone; after a command, -v is --verbose)."],
      ].freeze
      OPTION_WIDTH = 26
      SUMMARY = "Create a Rails API microservice, or turn an existing Rails app into one."

      # One indented line of a section: a label padded to the width of its column, then the description.
      Row = Data.define(:label, :description, :indent, :width) do
        def to_s
          "#{" " * indent}#{label.ljust(width - indent)}  #{description}"
        end
      end

      def initialize(cli)
        @cli = cli
      end

      def to_s
        [
          "aethorify #{VERSION} — #{SUMMARY}",
          "Usage: aethorify COMMAND [OPTIONS]",
          ["Commands:", *command_lines].join("\n"),
          ["Domain Commands:", *domain_lines].join("\n"),
          ["Global Options:", *option_lines].join("\n"),
          "Run `aethorify COMMAND --help` for the options of a command. More at #{@cli::HOMEPAGE}"
        ].join("\n\n")
      end

      private

      def command_lines
        commands = @cli.all_commands.except("help", *@cli.subcommands)
        commands.filter_map do |name, command|
          Row.new(name, command.description, 2, COMMAND_WIDTH).to_s unless command.hidden?
        end
      end

      def domain_lines
        @cli.subcommands.flat_map do |name|
          [Row.new(name, @cli.all_commands.fetch(name).description, 2, COMMAND_WIDTH).to_s, *nested_lines(name)]
        end
      end

      def nested_lines(name)
        @cli.subcommand_classes.fetch(name).commands.except("help").map do |sub, command|
          Row.new(sub, command.description, 4, COMMAND_WIDTH).to_s
        end
      end

      def option_lines
        rows = @cli::GLOBAL_OPTIONS.map(&:help_row) + EXTRA_OPTIONS
        rows.map { |label, description| Row.new(label, description, 2, OPTION_WIDTH).to_s }
      end
    end
  end
end
