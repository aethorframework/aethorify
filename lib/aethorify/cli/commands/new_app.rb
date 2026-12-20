# frozen_string_literal: true

require "stringio"
require_relative "../app_setup"
require_relative "../command_options"
require_relative "../identity"
require_relative "init"
require_relative "../prompt"
require_relative "../rails_cli"
require_relative "../reporter"
require_relative "../tool_runner"
require_relative "upgrade_actions"

module Aethorify
  module CLI
    module Commands
      # Creates a Rails API microservice (`aethorify new`): `rails new` with the options a service
      # needs, then `aethorify init`, `bundle install` and a RuboCop autocorrect pass.
      #
      # Output is short: one line per step, plus warnings and errors. `--verbose` also shows what the
      # steps print.
      class NewApp
        # `init` hints how to install the git hooks; `new` installs them itself.
        LEFTHOOK_HINT = "lefthook install"
        # Rails options for a service that lives in an Aethor ecosystem. Everything a service does
        # not own is left out: deployment (Kamal), the proxy (Thruster), Solid adapters, mail and
        # WebSockets. Active Storage stays.
        RAILS_FLAGS = %w[
          --api
          --database=postgresql
          --skip-bundle
          --skip-test
          --skip-rubocop
          --skip-kamal
          --skip-thruster
          --skip-solid
          --skip-action-mailer
          --skip-action-cable
          --skip-action-mailbox
          --skip-action-text
        ].freeze
        STEPS = [
          "aethorify init",
          "aethorify actions upgrade",
          "bundle install",
          "rubocop --autocorrect-all",
        ].freeze

        # Raised when the app cannot be created.
        class Error < StandardError
        end

        # Collaborators and inputs of one run.
        Env = Data.define(:name, :rails_args, :target, :rails, :prompt, :reporter, :tools, :options)

        # @param name [String] app name, also its directory and its alias
        # @param rails_args [Array<String>] extra options passed to `rails new`
        # @param tools [Hash] `rails:` ({RailsCli}) and `prompt:` ({Prompt}) collaborators
        def initialize(name:, rails_args: [], options: CLI::CommandOptions.defaults, io: $stdout, tools: {})
          @io = io
          @env = Env.new(
            name:,
            rails_args:,
            target: File.join(Dir.pwd, name),
            rails: tools.fetch(:rails) { CLI::RailsCli.new },
            prompt: tools.fetch(:prompt) { CLI::Prompt.new(output: io) },
            reporter: CLI::Reporter.new(io:, options:),
            tools: CLI::ToolRunner.new(io:, output: options.verbose? ? :stream : :quiet),
            options:,
          )
        end

        # @return [void]
        def call
          validate
          return preview if @env.options.dry_run?

          create
          setup
          @env.reporter.ok("Created #{@env.name}")
        end

        private

        def create
          ensure_rails
          generate
          init_app
          upgrade_actions
        end

        def setup
          CLI::AppSetup.new(target: @env.target, tools: @env.tools, reporter: @env.reporter).call
        end

        def validate
          target = @env.target
          CLI::Identity.resolve(root: target)
          raise Error, "#{@env.name} already exists" if File.exist?(target)
        rescue ArgumentError => error
          raise Error, error.message.sub("--alias", "app name")
        end

        def preview
          reporter = @env.reporter
          ["rails new #{rails_preview}", *STEPS].each { |step| reporter.run("Would run: #{step}") }
          reporter.ok("Dry-run complete for #{@env.name}")
        end

        def rails_preview
          [@env.name, *RAILS_FLAGS, *@env.rails_args].join(" ")
        end

        def ensure_rails
          return if @env.rails.installed?

          wanted = "Rails #{CLI::RailsCli::REQUIREMENT}"
          unless @env.prompt.confirm?("#{wanted} is not installed. Install it now?")
            raise Error, "#{wanted} is not installed. Run `#{CLI::RailsCli::INSTALL.join(" ")}` and try again."
          end

          @env.reporter.run("gem install rails -v '#{CLI::RailsCli::REQUIREMENT}'")
          raise Error, "gem install rails failed" unless @env.tools.run(*CLI::RailsCli::INSTALL)
        end

        def generate
          flags = rails_flags
          check_supported(flags)
          name = @env.name
          @env.reporter.run("rails new #{name}")
          raise Error, "rails new failed" unless @env.rails.new_app(name, flags, chdir: Dir.pwd)
        end

        def check_supported(flags)
          unsupported = @env.rails.unsupported(flags)
          raise Error, "this Rails does not support: #{unsupported.join(", ")}" if unsupported.any?
        end

        def init_app
          quietly("aethorify init") do |io|
            CLI::Commands::Init.new(root: @env.target, options: @env.options, io: io).call
          end
        end

        # Every workflow, the ones Rails wrote included, moves to the newest release of each action
        # (`aethorify actions upgrade`). Without network the pins stay at the majors of the templates.
        def upgrade_actions
          quietly("aethorify actions upgrade") do |io|
            CLI::Commands::UpgradeActions.new(root: @env.target, options: @env.options, io: io).call
          end
        rescue CLI::Commands::UpgradeActions::Error => error
          @env.reporter.warn("Actions not upgraded: #{error.message}")
        end

        # Runs a step that prints into a buffer; {#relay} shows its warnings and errors.
        def quietly(step)
          @env.reporter.run(step)
          buffer = StringIO.new
          yield buffer
          relay(buffer.string)
        end

        # Warnings and errors from `init`; everything else with `--verbose`.
        def relay(output)
          lines = output.lines.reject { |line| line.include?(LEFTHOOK_HINT) }
          lines = lines.grep(/\A\s*(warn|error)\s/) unless @env.options.verbose?
          @io.puts(lines) unless lines.empty?
        end

        def rails_flags
          [*RAILS_FLAGS, *@env.tools.quiet("--quiet"), *@env.rails_args]
        end
      end
    end
  end
end
