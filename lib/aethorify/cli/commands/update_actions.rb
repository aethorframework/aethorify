# frozen_string_literal: true

require_relative "../command_options"
require_relative "../reporter"
require_relative "../../capabilities/automation/lefthook_github_actions/actions/apply"
require_relative "../../apply/context"

module Aethorify
  module CLI
    module Commands
      # Moves dotted GitHub Actions pins (`@vN.M.P`) to the newest release of the same major
      # (`aethorify actions update`). Shared base for {UpgradeActions}.
      class UpdateActions
        # Raised when workflows are missing or apply cannot proceed.
        class Error < StandardError
        end

        def initialize(
          root:,
          options: CLI::CommandOptions.defaults,
          io: $stdout,
          latest: Capabilities::Automation::LefthookGithubActions::Actions::Latest.new
        )
          @env = Env.new(
            root: File.expand_path(root),
            options: options,
            reporter: CLI::Reporter.new(io: io, options: options),
            latest: latest,
          )
        end

        # @return [void]
        def call
          result = run_apply
          report_changes(result.changes)
          reporter = @env.reporter
          reporter.report(result.report)
          reporter.ok(completion_message)
        end

        protected

        def actions_scope
          :update
        end

        def completion_message
          dry_run? ? "Would update actions" : "Actions updated"
        end

        def dry_run?
          @env.options.dry_run?
        end

        private

        # Collaborator bag so UpgradeActions stays under Reek's ivar limit.
        Env = Data.define(:root, :options, :reporter, :latest)

        def run_apply
          apply = Capabilities::Automation::LefthookGithubActions::Actions::Apply.new(
            apply_context,
            latest: @env.latest,
            scope: actions_scope,
          )
          ready = apply.ready_error
          raise Error, ready.to_s if ready

          apply.apply
        end

        def report_changes(changes)
          changes.each { |change| report_change(change) }
        end

        def report_change(change)
          case change.status
          when :bumped
            report_bump(change)
          when :soft_skipped, :unresolved
            @env.reporter.warn(change.warning_message)
          end
        end

        def report_bump(change)
          @env.reporter.ok(change.bumped_message) if @env.options.verbose? || dry_run?
        end

        def apply_context
          Apply::Context.new(
            root: @env.root,
            mode: @env.options.dry_run? ? :dry_run : :apply
          )
        end
      end
    end
  end
end
