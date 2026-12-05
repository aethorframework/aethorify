# frozen_string_literal: true

require_relative "ruby_changes"

module Aethorify
  # The steps after `init` in a new app: install the gems and the git hooks, and align the Rails
  # code with the RuboCop rules `init` installed.
  class AppSetup
    LEFTHOOK = %w[bundle exec lefthook install -f].freeze
    RUBOCOP = RubyChanges::RUBOCOP

    # Raised when the gems cannot be installed.
    class Error < StandardError
    end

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
      @reporter.run("bundle install")
      raise Error, "bundle install failed" unless run("bundle", "install", *@tools.quiet("--quiet"))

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
