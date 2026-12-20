# frozen_string_literal: true

module Aethorify
  module CLI
    # The rows of the top-level help ({HelpText}): the commands, the domain commands with their verbs and the
    # global options, taken from the Thor command definitions. The flags `-h, --help` and `-v, --version` work
    # but have no row, as in `aethor help`.
    class HelpRows
      OPTION_WIDTH = 26
      GUTTER = 2
      # `help` is Thor's own command; its row is fixed here, as in `aethor help`.
      HELP = ["help", "Describe available commands or one specific command"].freeze

      # One indented line of a section: a label padded to the width of its column, then the description.
      Row = Data.define(:label, :description, :indent, :width) do
        # @param ink [AethorKit::Style::Ink]
        # @return [String] the label in bold and the description in grey where the terminal shows color
        def render(ink)
          padding = " " * [width - indent - label.size, 0].max
          "#{" " * indent}#{ink.strong(label)}#{padding}#{" " * GUTTER}#{ink.muted(description)}"
        end
      end

      # @param cli [Class] the Thor class whose commands are listed
      def initialize(cli)
        @cli = cli
      end

      # @return [Array<Row>] the commands that act on an application, then `help`
      def commands
        commands = @cli.all_commands.except("help", *@cli.subcommands)
        rows = commands.filter_map do |name, command|
          Row.new(name, command.description, 2, command_width) unless command.hidden?
        end
        [*rows, Row.new(*HELP, 2, command_width)]
      end

      # @return [Hash{String => Array<Row>}] for each domain (`Actions`, `Gems`), the rows of its verbs, each
      #   labelled with what is typed (`actions update`)
      def domains
        @cli.subcommands.to_h { |name| [name.capitalize, domain_rows(name)] }
      end

      # @param width [Integer] the column the descriptions start at
      # @return [Array<Row>]
      def options(width = OPTION_WIDTH)
        pairs.map { |label, description| Row.new(label, description, 2, width) }
      end

      # @return [Integer] the width of the options column: the longest label, as `aethor help` sizes it
      def option_width
        pairs.map { |label, _| label.size }.max + 2 + GUTTER
      end

      private

      def domain_rows(name)
        verbs(name).map { |verb, command| Row.new("#{name} #{verb}", command.description, 2, command_width) }
      end

      def verbs(name)
        @cli.subcommand_classes.fetch(name).commands.except("help")
      end

      def verb_labels(name)
        verbs(name).keys.map { |verb| "#{name} #{verb}" }
      end

      # The column the descriptions of the commands start at, the same in every section: the longest label.
      def command_width
        labels = [*@cli.all_commands.keys, *@cli.subcommands.flat_map { |name| verb_labels(name) }]
        2 + labels.map(&:size).max
      end

      def pairs
        @cli::GLOBAL_OPTIONS.map(&:help_row)
      end
    end
  end
end
