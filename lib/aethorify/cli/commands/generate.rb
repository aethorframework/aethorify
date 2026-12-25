# frozen_string_literal: true

require_relative "../command_options"
require_relative "generate/plan"
require_relative "../../support/process_runner"
require_relative "../reporter"
require_relative "../ruby_changes"

module Aethorify
  module CLI
    module Commands
      # Runs a generator (`aethorify g COMMAND ...`). `resource`, `entity`, `page` and `endpoint` run a Rails
      # generator and then add the Aethor layer: a Blueprinter blueprint, Dry::Validation contracts, an
      # rswag spec, and JSON:API controllers (see CLI::Commands::Generate::Plan). Any other generator Rails offers works
      # as in `bin/rails generate`.
      class Generate
        # The Aethor generators come with the gem, so the app needs it in its Gemfile.
        GEM_LINE = /^\s*gem\s+["']aethorify["']/
        PRETEND = "--pretend"

        # Raised when the generator cannot run.
        class Error < StandardError
        end

        # @param args [Array<String>] the command and its arguments
        def initialize(args:, options: CLI::CommandOptions.defaults, io: $stdout, root: Dir.pwd)
          @args = args
          @options = options
          @root = root
          @reporter = CLI::Reporter.new(io: io, options: options)
        end

        # @return [void]
        def call
          check
          generate(CLI::Commands::Generate::Plan.new(@args))
        rescue CLI::Commands::Generate::Plan::Error => error
          raise Error, error.message
        end

        private

        def check
          raise Error, "missing generator: aethorify g GENERATOR [ARGS]" if @args.empty?
          raise Error, "not a Rails app (missing bin/rails)" unless File.file?(rails_path)
        end

        def generate(plan)
          require_layer(plan.layer)
          autocorrecting { plan.steps.each { |step| run_rails([*step, *pretend]) } }
        end

        def autocorrecting
          changes = CLI::RubyChanges.new(@root)
          before = changes.snapshot
          yield
          autocorrect(changes, before)
        end

        def require_layer(layer)
          return unless layer
          return if File.read(File.join(@root, "Gemfile")).match?(GEM_LINE)

          raise Error,
            "the #{layer} generator comes with the aethorify gem, which the Gemfile lacks: run aethorify init"
        rescue Errno::ENOENT
          raise Error, "not a Rails app (missing Gemfile)"
        end

        def autocorrect(changes, before)
          return if @options.dry_run?

          @reporter.warn("RuboCop still reports offenses: run bundle exec rubocop") unless changes.autocorrect(before)
        end

        def rails_path
          File.join(@root, "bin/rails")
        end

        def pretend
          @options.dry_run? ? [PRETEND] : []
        end

        def run_rails(arguments)
          return if Support::ProcessRunner.stream(rails_path, "generate", *arguments, chdir: @root)

          raise Error, "rails generate #{arguments.first} failed"
        end
      end
    end
  end
end
