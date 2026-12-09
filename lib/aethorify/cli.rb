# frozen_string_literal: true

require "thor"
require_relative "cli/help_text"
require_relative "cli_runner"
require_relative "command_options"
require_relative "generate"
require_relative "init"
require_relative "new_app"
require_relative "update_actions"
require_relative "update_gems"
require_relative "upgrade_actions"
require_relative "upgrade_gems"
require_relative "version"

module Aethorify
  # Thor front-end for `exe/aethorify`.
  #
  # Run it through {.run}, which returns the process exit status.
  class CLI < Thor
    COMMAND_ERRORS = [
      ArgumentError,
      GemSetup::Error,
      Generate::Error,
      Init::Error,
      NewApp::Error,
      RailsCli::Error,
      UpdateActions::Error,
      UpdateGems::Error,
    ].freeze
    HOMEPAGE = "https://aethorframework.org/"

    # A flag accepted by every command, defined once for Thor and for `--help`.
    GlobalOption = Data.define(:name, :short, :description) do
      def label
        [short, "--#{name.to_s.tr("_", "-")}"].compact.join(", ")
      end

      def help_row
        [label, description]
      end

      def to_class_option
        [name, { type: :boolean, aliases: short, desc: description }]
      end
    end

    GLOBAL_OPTIONS = [
      GlobalOption.new(:dry_run, nil, "Report changes without writing"),
      GlobalOption.new(:verbose, "-v", "Print per-file status lines")
    ].freeze

    # Behavior shared by the top-level CLI and its subcommands.
    module Shared
      class << self
        def included(base)
          base.extend(ClassMethods)
          base.shared_options
        end
      end

      # Class-level settings shared by every Thor class in the CLI.
      module ClassMethods
        def basename
          "aethorify"
        end

        def exit_on_failure?
          true
        end

        def shared_options
          check_unknown_options!
          remove_command :tree
          GLOBAL_OPTIONS.each { |option| class_option(*option.to_class_option) }
        end
      end

      private

      def run_command(command_class)
        command_class.new(root: Dir.pwd, options: command_options).call
      end

      def command_options(scope: :gaps)
        CommandOptions.new(
          mode: options[:dry_run] ? :dry_run : :apply,
          verbosity: options[:verbose] ? :verbose : :quiet,
          scope: scope
        )
      end
    end

    # `aethorify gems ...`
    class Gems < Thor
      include Shared

      desc "update", "Update gems to the newest patch and minor releases the Gemfile allows (bundle update)."
      def update
        run_command(UpdateGems)
      end

      desc "upgrade", "Upgrade gems to the latest stable versions, majors included: rewrite ~> pins, then bundle update."
      def upgrade
        run_command(UpgradeGems)
      end
    end

    # `aethorify actions ...`
    class Actions < Thor
      include Shared

      desc "update", "Update version-pinned actions (@vN.M.P) to the newest release of the same major."
      def update
        run_command(UpdateActions)
      end

      desc "upgrade", "Upgrade actions to the latest stable versions, majors included: @vN and @vN.M.P pins."
      def upgrade
        run_command(UpgradeActions)
      end
    end

    include Shared

    map "--version" => :version
    map "g" => :generate

    desc "init", "Apply the conventions the current Rails app is missing."
    method_option :alias, type: :string, aliases: "-a", banner: "NAME",
      desc: "App alias for templates (default: app directory name)"
    method_option :force, type: :boolean, desc: "Re-apply every convention, even if already present"
    def init
      init_options = command_options(scope: options[:force] ? :force : :gaps)
      Init.new(
        root: Dir.pwd,
        app_alias: options[:alias],
        options: init_options,
        tools: ToolRunner.new(output: init_options.verbose? ? :stream : :quiet)
      ).call
    end

    desc "new NAME [-- RAILS_OPTIONS]", "Create a Rails API microservice and apply the Aethor conventions."
    method_option :yes, type: :boolean, aliases: "-y", desc: "Install Rails without asking if it is missing"
    def new(name, *rails_args)
      NewApp.new(
        name: name,
        rails_args: rails_args,
        options: command_options,
        tools: { prompt: Prompt.new(answers: options[:yes] ? :yes : :ask) }
      ).call
    end

    desc "generate GENERATOR [ARGS]", "Run a generator (alias: g): resource, entity, page and endpoint, or any Rails generator."
    stop_on_unknown_option! :generate
    def generate(*args)
      Generate.new(args: args, options: command_options).call
    end

    desc "actions", "Integrated GitHub Actions workflows."
    subcommand "actions", Actions

    desc "gems", "Integrated gems."
    subcommand "gems", Gems

    desc "version", "Print the gem version.", hide: true
    def version
      puts VERSION
    end

    extend CliRunner
  end
end
