# frozen_string_literal: true

require_relative "gem_setup"
require_relative "ruby_changes"

module Aethorify
  # The steps after `init` in a new app: install and pin the gems, install the git hooks, and align
  # the Rails code with the RuboCop rules `init` installed.
  class AppSetup
    LEFTHOOK = %w[bundle exec lefthook install -f].freeze
    RUBOCOP = RubyChanges::RUBOCOP

    # @param target [String] the app directory
    # @param tools [ToolRunner]
    # @param reporter [Reporter]
    def initialize(target:, tools:, reporter:)
      @target = target
      @tools = tools
      @reporter = reporter
    end

    # @return [void]
    def call
      # A new app: every gem is frozen, the ones Rails wrote included.
      GemSetup.new(target: @target, tools: @tools, reporter: @reporter, scope: :all).call
      warn_unless(LEFTHOOK, "Run: #{LEFTHOOK.join(" ")}")
      @reporter.run("rubocop --autocorrect-all")
      warn_unless(RUBOCOP, "RuboCop still reports offenses: run bundle exec rubocop")
    end

    private

    def warn_unless(command, message)
      @reporter.warn(message) unless run(*command)
    end

    def run(*command)
      @tools.run(*command, chdir: @target)
    end
  end
end
