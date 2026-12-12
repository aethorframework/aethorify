# frozen_string_literal: true

require_relative "../command_options"
require_relative "../reporter"
require_relative "../../standardize/apply_context"
require_relative "../../standardize/gems_apply"

module Aethorify
  module CLI
    module Commands
      # Runs a conservative Gemfile.lock update (`aethorify gems update`).
      # Shared base for {UpgradeGems}.
      class UpdateGems
        # Raised when Gemfile/lock is missing or bundle update fails.
        class Error < StandardError
        end

        def initialize(root:, options: CLI::CommandOptions.defaults, io: $stdout)
          @root = File.expand_path(root)
          @options = options
          @reporter = CLI::Reporter.new(io: io, options: options)
        end

        # @return [void]
        def call
          result = run_apply
          @reporter.report(result.report)
          result.raise_bundle_failure(Error)
          @reporter.ok(completion_message)
        end

        private

        def run_apply
          apply = Standardize::GemsApply.new(
            apply_context,
            mode: gems_mode,
            output: @options.verbose? ? :stream : :silent
          )
          ready = apply.ready_error
          raise Error, ready.to_s if ready

          apply.apply
        end

        protected

        def gems_mode
          :conservative
        end

        def completion_message
          dry_run? ? "Would update gems" : "Gems updated"
        end

        def dry_run?
          @options.dry_run?
        end

        private

        def apply_context
          Standardize::ApplyContext.new(
            root: @root,
            mode: dry_run? ? :dry_run : :apply
          )
        end
      end
    end
  end
end
