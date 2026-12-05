# frozen_string_literal: true

require_relative "command_options"
require_relative "generate_plan"
require_relative "process_runner"
require_relative "reporter"
require_relative "ruby_changes"

module Aethorify
  # Runs a generator (`aethorify g COMMAND ...`). `resource`, `entity`, `page` and `endpoint` run a Rails
  # generator and then add the Aethor layer: a Blueprinter blueprint, Dry::Validation contracts, an
  # rswag spec, and JSON:API controllers (see GeneratePlan). Any other generator Rails offers works
  # as in `bin/rails generate`.
  class Generate
    GENERATORS = {
      "aethor:endpoint" => "lib/generators/aethor/endpoint/endpoint_generator.rb",
      "aethor:page" => "lib/generators/aethor/page/page_generator.rb",
    }.freeze
    PRETEND = "--pretend"

    # Raised when the generator cannot run.
    class Error < StandardError
    end

    # @param args [Array<String>] the command and its arguments
    def initialize(args:, options: CommandOptions.defaults, io: $stdout, root: Dir.pwd)
      @args = args
      @options = options
      @root = root
      @reporter = Reporter.new(io: io, options: options)
    end

    # @return [void]
    def call
      check
      generate(GeneratePlan.new(@args))
    rescue GeneratePlan::Error => error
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
      changes = RubyChanges.new(@root)
      before = changes.snapshot
      yield
      autocorrect(changes, before)
    end

    def require_layer(layer)
      return unless layer
      return if File.file?(File.join(@root, GENERATORS.fetch(layer)))

      raise Error, "the #{layer} generator is missing: run aethorify init"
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
      return if ProcessRunner.stream(rails_path, "generate", *arguments, chdir: @root)

      raise Error, "rails generate #{arguments.first} failed"
    end
  end
end
