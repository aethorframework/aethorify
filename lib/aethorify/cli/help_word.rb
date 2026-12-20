# frozen_string_literal: true

require "thor"

module Aethorify
  module CLI
    # Routes the word `help` around a command to Thor's help command, so `aethorify init help`, `aethorify
    # actions update help` and `aethorify help gems upgrade` show the help of that command, as `--help` does.
    class HelpWord
      HELP = "help"
      OPTION = /\A-/
      TERMINATOR = "--"

      # @param argv [Array<String>]
      # @param cli [Class] the Thor class whose commands the words may name
      def initialize(argv, cli)
        @argv = argv
        @cli = cli
      end

      # Options and the values they take are left out: the help page of a command does not depend on them,
      # and `init --alias help` runs `init` with the alias `help`.
      #
      # @return [Array<String>, nil] the command line Thor should run; nil when +argv+ asks for no help
      def route
        operands = words
        first, *rest = operands
        *path, last = operands
        return help_for(rest) if first == HELP

        help_for(path) if last == HELP
      end

      private

      # Thor's own parser takes the options out, so the forms it accepts (`--alias help`, `--alias=help`,
      # stacked short options such as `-va help`) are read as Thor reads them. What follows a `--` is not
      # read at all: `new -- help` hands `help` to Rails, as `new NAME [-- RAILS_OPTIONS]` says.
      #
      # @return [Array<String>] the words of +argv+ that are neither options nor the value of one
      def words
        remaining = parsed.remaining
        stop_on_unknown? ? remaining.take_while { |arg| !arg.match?(OPTION) } : remaining.grep_v(OPTION)
      rescue Thor::Error
        [] # a value Thor rejects: nothing to route, and Thor reports it when it runs the command
      end

      def parsed
        Thor::Options.new(options, {}, stop_on_unknown?, true).tap { |parser| parser.parse(before_terminator) }
      end

      # @return [Array<String>] +argv+ up to the first `--`
      def before_terminator
        @argv.take_while { |arg| arg != TERMINATOR }
      end

      # The command the options belong to. A leading `help` is not that command: `help init --alias api`
      # takes the options of `init`.
      #
      # @return [Thor::Command, nil]
      def command
        @command ||= begin
          operands = before_terminator.grep_v(OPTION)
          command_for(operands.first == HELP ? operands.drop(1) : operands)
        end
      end

      # A command that stops at its first unknown option hands the rest of the line to someone else
      # (`generate` hands it to Rails), so a `help` after that option is not ours.
      def stop_on_unknown?
        @cli.stop_on_unknown_option?(command)
      end

      # @return [Hash{Symbol => Thor::Option}] the options of the command and the ones every command takes
      def options
        @cli.class_options.merge(command&.options || {})
      end

      def command_for(words)
        name, verb = words
        return @cli.subcommand_classes.fetch(name).commands[verb] if verb && verb?(name, verb)

        @cli.all_commands[@cli.map.fetch(name, name).to_s] if name
      end

      # @param path [Array<String>] the words that name a command or a command of a group
      def help_for(path)
        case path
        in [name] then [HELP, name] if command?(name)
        in [group, verb] then [group, HELP, verb] if verb?(group, verb)
        else nil
        end
      end

      def command?(name)
        @cli.all_commands.key?(@cli.map.fetch(name, name).to_s)
      end

      def verb?(group, verb)
        @cli.subcommands.include?(group) && @cli.subcommand_classes.fetch(group).commands.key?(verb)
      end
    end
  end
end
