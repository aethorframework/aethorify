# frozen_string_literal: true

require_relative "console_shell"
require_relative "help_rows"

module Aethorify
  module CLI
    # The help page of a command and of a group (`aethorify init help`, `aethorify actions help`), in the layout
    # of `aethor`: the usage, what the command does and its options, or the commands of the group, with the
    # titles in the violet of the brand and the commands and options in bold where the terminal shows color.
    #
    # Extended into every Thor class of the CLI by {App::ClassMethods}.
    module CommandHelp
      # Thor's own `help` command, with the long description and the examples the others have.
      HELP = Thor::Command.new(
        "help",
        "Describe available commands or one specific command",
        AethorKit::Cli::HelpRenderer.long_help(
          "List the commands, or describe COMMAND and its options.",
          ["aethorify help", "aethorify help init", "aethorify init help"],
        ),
        true,
        "help [COMMAND]",
      )

      # The words after `aethorify` that reach a group: `["actions"]` for `aethorify actions update`.
      #
      # @return [Array<String>] empty for the top-level commands
      def help_path
        []
      end

      # @param command [Thor::Command]
      # @return [String] the usage line of +command+, with the path of its group
      def banner(command, *)
        [basename, *help_path, command.usage].join(" ")
      end

      # The help of one command: usage, description, then its options and the global ones.
      #
      # @param shell [Thor::Shell]
      # @param command_name [String]
      # @return [void]
      def command_help(shell, command_name)
        command = help_command(normalize_command_name(command_name))
        AethorKit::Cli::HelpRenderer.new(shell, self).header(command)
        class_options_help(shell, nil => command.options.values) unless command.equal?(HELP)
      end

      # The help of a group lists its commands; the top-level help is {HelpText}'s.
      #
      # @param shell [Thor::Shell]
      # @return [void]
      def help(shell, *)
        return super if help_path.empty?

        group_help(shell, AethorKit::Style.on(shell))
      end

      protected

      # @param shell [Thor::Shell]
      # @param options [Array<Thor::Option>]
      # @param group_name [String, nil]
      # @return [void]
      def print_options(shell, options, group_name = nil)
        AethorKit::Cli::HelpRenderer.new(shell, self).options(options, group_name)
      end

      private

      def help_command(meth)
        return HELP if meth == "help" && help_path.empty?

        all_commands[meth] || handle_no_command_error(meth)
      end

      def group_help(shell, ink)
        prefix = help_path.join(" ")
        rows = group_rows(prefix).map { |row| row.render(ink) }
        lines = [
          "#{ink.accent("Usage")}:  #{basename} #{prefix} COMMAND [OPTIONS]",
          "",
          "#{ink.accent(prefix.capitalize)}:",
          *rows,
        ]
        shell.say(lines.join("\n"))
      end

      def group_rows(prefix)
        width = group_width(prefix)
        group_commands.map { |name, command| HelpRows::Row.new("#{prefix} #{name}", command.description, 2, width) }
      end

      def group_width(prefix)
        2 + prefix.size + 1 + group_commands.keys.map(&:size).max
      end

      def group_commands
        all_commands.except("help")
      end
    end
  end
end
