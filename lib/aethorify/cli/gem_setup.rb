# frozen_string_literal: true

require_relative "../standardize/contract"
require_relative "../standardize/gem_catalog"
require_relative "../standardize/gemfile_pins"
require_relative "../support/process_runner"
require_relative "../standardize/gemfile_rewriter"
require_relative "../standardize/outdated_versions"

module Aethorify
  module CLI
    # Installs the gems of an app and freezes them: `bundle install` resolves the newest releases, the
    # Gemfile gets a `~> X.Y` pin for each, and a second `bundle install` records the pins in
    # Gemfile.lock.
    #
    # Which gems are frozen depends on whose Gemfile it is. In an app `aethorify new` just created
    # (+all: true+) every direct gem is, the ones Rails wrote included (`gem "pg", "~> 1.1"` becomes
    # `"~> 1.7"`), so the app starts with the Gemfile `aethorify gems upgrade` would leave. In an
    # existing app only the gems `init` added are, and the operator's own lines are left as they are.
    class GemSetup
      GEMFILE = "Gemfile"
      LOCKFILE = "Gemfile.lock"
      # Newer releases of the direct gems than the ones installed. Exit 1 when there are any.
      OUTDATED = %w[bundle outdated --parseable --only-explicit].freeze
      # The gems `init` adds, with the constraint it writes: the ones to freeze.
      PINS = Standardize::GemfilePins.new(Standardize::GemCatalog.constraints(Standardize::Contract::DOCUMENT).freeze)

      # Raised when the gems cannot be installed.
      class Error < StandardError
      end

      # @param target [String] the app directory
      # @param tools [CLI::ToolRunner]
      # @param reporter [CLI::Reporter]
      # @param scope [Symbol] +:catalog+ freezes the gems `init` added; +:all+ every direct gem
      def initialize(target:, tools:, reporter:, scope: :catalog)
        @target = target
        @tools = tools
        @reporter = reporter
        @scope = scope
      end

      # @return [void]
      def call
        @reporter.run("bundle install")
        install
        install if pin
        report_held_back if @scope == :all
      end

      private

      # Bundler already installed the newest release each pin allows. A newer release outside it is a
      # major a catalog cap or Rails holds back on purpose (doc/standards.md, pins): say so.
      def report_held_back
        outdated = Support::ProcessRunner.capture(*OUTDATED, chdir: @target).stdout
        Standardize::OutdatedVersions.parse(outdated).each do |name, newest|
          @reporter.warn("Held back by its pin: #{name} #{newest}")
        end
      end

      def install
        success = @tools.run("bundle", "install", *@tools.quiet("--quiet"), chdir: @target)
        raise Error, "bundle install failed" unless success
      end

      # @return [Boolean] whether the Gemfile changed
      def pin
        lock = lockfile_body
        return false unless lock

        [PINS.rewrite(path(GEMFILE), lock), @scope == :all && pin_all(lock)].any?
      end

      def lockfile_body
        lockfile = path(LOCKFILE)
        File.read(lockfile) if File.file?(lockfile)
      end

      # Every direct gem to the minor Bundler resolved, keeping the segments of its current pin.
      def pin_all(lock)
        gemfile = path(GEMFILE)
        before = File.read(gemfile)
        after = Standardize::GemfileRewriter.apply(before, lock)
        (after != before).tap { |changed| File.write(gemfile, after) if changed }
      end

      def path(name)
        File.join(@target, name)
      end
    end
  end
end
