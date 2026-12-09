# frozen_string_literal: true

require_relative "standardize/contract"
require_relative "standardize/gem_catalog"
require_relative "standardize/gemfile_pins"

module Aethorify
  # Installs the gems of an app and freezes the ones `init` added without a version: `bundle install`
  # resolves their newest releases, the Gemfile gets a `~> X.Y` pin for each, and a second
  # `bundle install` records the pins in Gemfile.lock.
  class GemSetup
    GEMFILE = "Gemfile"
    LOCKFILE = "Gemfile.lock"
    # The gems `init` adds, with the constraint it writes: the ones to freeze.
    PINS = Standardize::GemfilePins.new(Standardize::GemCatalog.constraints(Standardize::Contract::DOCUMENT).freeze)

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
      install
      install if pin
    end

    private

    def install
      success = @tools.run("bundle", "install", *@tools.quiet("--quiet"), chdir: @target)
      raise Error, "bundle install failed" unless success
    end

    # @return [Boolean] whether the Gemfile changed
    def pin
      lockfile = path(LOCKFILE)
      return false unless File.file?(lockfile)

      PINS.rewrite(path(GEMFILE), File.read(lockfile))
    end

    def path(name)
      File.join(@target, name)
    end
  end
end
