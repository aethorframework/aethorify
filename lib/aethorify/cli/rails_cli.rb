# frozen_string_literal: true

require "rbconfig"
require_relative "../support/process_runner"

module Aethorify
  module CLI
    # Finds and runs the `rails` command-line tool of the Rails installed with RubyGems, inside the
    # range of Rails versions aethorify supports.
    class RailsCli
      # Raised when the `rails` command of the installed Rails cannot run.
      class Error < StandardError
      end

      GEM_NAME = "railties"
      # The Rails versions the templates of `init` are written for. Raise it in an aethorify release,
      # after the Canary workflow passes with the new major (see docs/workflows/raising-a-gem-cap.md).
      REQUIREMENT = "~> 8.0"

      # Both scripts run in a fresh Ruby outside the current bundle, so the answer does not depend
      # on the Gemfile of the directory `aethorify` was started from.
      INSTALLED = %(exit(Gem::Specification.find_all_by_name("#{GEM_NAME}", "#{REQUIREMENT}").any? ? 0 : 1)).freeze
      LOAD_RAILS = [RbConfig.ruby, "-e", %(load Gem.bin_path("#{GEM_NAME}", "rails", "#{REQUIREMENT}"))].freeze

      # Installs the newest Rails inside {REQUIREMENT}, without its documentation.
      INSTALL = ["gem", "install", "rails", "--version", REQUIREMENT, "--no-document"].freeze

      # @param runner [#capture, #stream] runs the commands
      def initialize(runner: Support::ProcessRunner)
        @runner = runner
      end

      # @return [Boolean] whether a Rails inside {REQUIREMENT} is installed
      def installed?
        @runner.capture(RbConfig.ruby, "-e", INSTALLED).success
      end

      # @param flags [Array<String>] long options such as `--skip-kamal` or `--database=postgresql`
      # @return [Array<String>] the flags `rails new` does not know in the installed version
      # @raise [Error] when `rails new --help` does not run, so no flag can be checked
      def unsupported(flags)
        help = help_text
        flags.reject { |flag| help.include?(flag.split("=").first) }
      end

      # Runs `rails new NAME ARGS` in +chdir+ with the newest Rails inside {REQUIREMENT}, streaming
      # its output.
      #
      # @return [Boolean]
      def new_app(name, args, chdir:)
        @runner.stream(*LOAD_RAILS, "new", name, *args, chdir: chdir) == true
      end

      private

      def help_text
        @runner.capture(*LOAD_RAILS, "new", "--help").stdout_or_raise(Error, "`rails new --help`")
      end
    end
  end
end
