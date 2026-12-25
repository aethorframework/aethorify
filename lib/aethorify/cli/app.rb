# frozen_string_literal: true

require "thor"
require_relative "command_help"
require_relative "help_text"
require_relative "runner"
require_relative "command_options"
require_relative "commands/generate"
require_relative "commands/init"
require_relative "commands/new_app"
require_relative "commands/update_actions"
require_relative "commands/update_gems"
require_relative "commands/upgrade_actions"
require_relative "commands/upgrade_gems"
require_relative "../version"

module Aethorify
  module CLI
    # Thor front-end for `exe/aethorify`.
    #
    # Run it through {CLI.run}, which returns the process exit status.
    class App < Thor
      COMMAND_ERRORS = [
        ArgumentError,
        CLI::GemSetup::Error,
        CLI::Commands::Generate::Error,
        CLI::Commands::Init::Error,
        CLI::Commands::NewApp::Error,
        CLI::RailsCli::Error,
        CLI::Commands::UpdateActions::Error,
        CLI::Commands::UpdateGems::Error,
      ].freeze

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
        GlobalOption.new(:dry_run, nil, "Show the changes without writing them"),
        GlobalOption.new(:verbose, "-v", "Show a line for each file")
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
          include CLI::CommandHelp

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
          check_json_option
          CLI::CommandOptions.new(
            mode: options[:dry_run] ? :dry_run : :apply,
            verbosity: options[:verbose] ? :verbose : :quiet,
            scope: scope,
            output: options[:json] ? :json : :text
          )
        end

        def check_json_option
          raise ArgumentError, "--json needs --dry-run" if options[:json] && !options[:dry_run]
        end
      end

      # `aethorify gems ...`
      class Gems < Thor
        include Shared

        class << self
          def help_path = ["gems"]
        end

        desc "update", "Update gems within the Gemfile constraints (bundle update)"
        long_desc AethorKit::Cli::HelpRenderer.long_help(
          "Run bundle update: every gem moves to the newest release the Gemfile allows.",
          ["aethorify gems update", "aethorify gems update --dry-run"],
        )
        def update
          run_command(CLI::Commands::UpdateGems)
        end

        desc "upgrade", "Upgrade gems to the latest stable versions, majors included"
        long_desc AethorKit::Cli::HelpRenderer.long_help(
          "Raise the ~> pins of the Gemfile to the latest stable releases, majors included, then run bundle update.",
          ["aethorify gems upgrade", "aethorify gems upgrade --dry-run"],
        )
        def upgrade
          run_command(CLI::Commands::UpgradeGems)
        end
      end

      # `aethorify actions ...`
      class Actions < Thor
        include Shared

        class << self
          def help_path = ["actions"]
        end

        desc "update", "Update pinned actions to the newest release of the same major"
        long_desc AethorKit::Cli::HelpRenderer.long_help(
          "Move each action of .github/workflows pinned to vN.M.P to the newest release of its major.",
          ["aethorify actions update", "aethorify actions update --dry-run"],
        )
        def update
          run_command(CLI::Commands::UpdateActions)
        end

        desc "upgrade", "Upgrade actions to the latest stable versions, majors included"
        long_desc AethorKit::Cli::HelpRenderer.long_help(
          "Move every action of .github/workflows to its latest stable release, majors included, and keep the " \
          "form of its pin (@vN or @vN.M.P).",
          ["aethorify actions upgrade", "aethorify actions upgrade --dry-run"],
        )
        def upgrade
          run_command(CLI::Commands::UpgradeActions)
        end
      end

      include Shared

      map "g" => :generate

      desc "init", "Apply the missing Aethor conventions to the current Rails app"
      long_desc AethorKit::Cli::HelpRenderer.long_help(
        "Add to the current Rails app the Aethor conventions it is missing: JSON:API, API docs, container, CI " \
        "and hooks, quality tools, operations, agent guides and the service manifest (aethor.yml). What is in " \
        "place stays; " \
        "--force applies every convention again. Safe to run again.",
        ["aethorify init", "aethorify init --dry-run", "aethorify init --dry-run --json", "aethorify init --force"],
      )
      method_option :alias, type: :string, aliases: "-a", banner: "NAME",
        desc: "Name of the app in the templates (default: its directory name)"
      method_option :force, type: :boolean, desc: "Apply every convention again, even those in place"
      method_option :json,
        type: :boolean,
        desc: "With --dry-run, print the changes as one JSON document"
      def init
        init_options = command_options(scope: options[:force] ? :force : :gaps)
        CLI::Commands::Init.new(
          root: Dir.pwd,
          app_alias: options[:alias],
          options: init_options,
          tools: CLI::ToolRunner.new(output: init_options.verbose? ? :stream : :quiet)
        ).call
      end

      desc "new NAME [-- RAILS_OPTIONS]", "Create a Rails API microservice with the Aethor conventions"
      long_desc AethorKit::Cli::HelpRenderer.long_help(
        "Create the Rails API app NAME in the current directory and run aethorify init in it. Options after -- " \
        "go to rails new. When Rails is missing it is installed first, after asking.",
        ["aethorify new billing", "aethorify new billing -- --database=postgresql", "aethorify new billing --yes"],
      )
      method_option :yes, type: :boolean, aliases: "-y", desc: "Install Rails without asking when it is missing"
      def new(name, *rails_args)
        CLI::Commands::NewApp.new(
          name: name,
          rails_args: rails_args,
          options: command_options,
          tools: { prompt: CLI::Prompt.new(answers: options[:yes] ? :yes : :ask) }
        ).call
      end

      desc "generate GENERATOR [ARGS]", "Run a generator (alias g): resource, entity, page, endpoint or any Rails one"
      long_desc AethorKit::Cli::HelpRenderer.long_help(
        "Run an Aethor generator in the current app: resource, entity, page or endpoint, each a Rails generator " \
        "with the Aethor layer on top (blueprint, contracts, rswag spec). Any other Rails generator runs as with " \
        "bin/rails generate. GENERATOR --help shows its options.",
        [
          "aethorify g resource Order total:decimal",
          "aethorify g endpoint orders --collection",
          "aethorify g model Tag name:string",
          "aethorify g resource --help",
        ],
      )
      stop_on_unknown_option! :generate
      def generate(*args)
        CLI::Commands::Generate.new(args: args, options: command_options).call
      end

      desc "actions", "Update or upgrade the GitHub Actions workflows"
      subcommand "actions", Actions

      desc "gems", "Update or upgrade the gems of the Gemfile"
      subcommand "gems", Gems

      extend Runner
    end
  end
end
