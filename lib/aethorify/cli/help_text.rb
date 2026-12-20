# frozen_string_literal: true

require_relative "../version"
require_relative "console_shell"
require_relative "help_rows"

module Aethorify
  # The `aethorify` command (see cli.rb).
  module CLI
    # Renders the top-level `--help` from the Thor command definitions, in the layout of `aethor help`. On a
    # terminal that shows it, the mark of Aethor stands at the top with the wordmark and the version beside it,
    # then the usage and the global options when they fit ({AethorKit::Logo}); the sections follow, their
    # titles in violet, the commands in bold and their descriptions in grey. In a pipe, or with NO_COLOR, the
    # text has no logo and no color.
    class HelpText
      USAGE = "Usage: aethorify COMMAND [OPTIONS]"
      SUMMARY = "Create a Rails API microservice, or turn an existing Rails app into one."

      # @param cli [Class] the Thor class whose commands are listed
      # @param terminal [AethorKit::Logo::Terminal] what the terminal can show
      # @param shell [Thor::Shell] where the text is going, to know whether it shows color
      def initialize(cli, terminal: AethorKit::Logo::Terminal.detect, shell: ConsoleShell.new($stdout))
        @cli = cli
        @terminal = terminal
        @rows = HelpRows.new(cli)
        @ink = AethorKit::Style.on(shell)
      end

      # @return [String]
      def to_s
        (@terminal.art ? with_logo : plain).join("\n\n")
      end

      private

      def plain
        ["aethorify #{VERSION} — #{SUMMARY}", USAGE, *sections, section("Global Options", @rows.options)]
      end

      # The logo with the usage and the global options beside it when they fit; else the logo, then the usage
      # and the options as the first and the last parts.
      def with_logo
        options = @rows.options(@rows.option_width)
        beside = [USAGE, "", *options.map { |row| row.render(@ink) }]
        return [logo(beside), *sections] if AethorKit::Logo.fits?(@terminal, beside)

        [logo, USAGE, *sections, section("Global Options", options)]
      end

      def logo(side = nil)
        AethorKit::Logo.lines(@terminal, side:).join("\n").rstrip
      end

      def sections
        [section("Applications", @rows.commands), *@rows.domains.map { |title, rows| section(title, rows) }]
      end

      def section(title, rows)
        ["#{@ink.accent(title)}:", *rows.map { |row| row.render(@ink) }].join("\n")
      end
    end
  end
end
