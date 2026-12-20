# frozen_string_literal: true

require_relative "../command_options"
require_relative "../gem_setup"
require_relative "../supported_rails"
require_relative "../identity"
require_relative "../presence"
require_relative "../reporter"
require_relative "../../apply/context"
require_relative "../../capabilities"

module Aethorify
  module CLI
    module Commands
      # Applies the default adapter of every capability the app does not have yet (`aethorify init`).
      # With `scope: :force`, re-runs every adapter even when already present (latest templates and
      # patches). Files marked `skip_existing` are still not overwritten; surgical patches (e.g. Reek
      # exclude_paths) still run.
      class Init
        # Raised when the checkout is not a Rails app or an adapter cannot apply.
        class Error < StandardError
        end

        # Immutable inputs shared across the adapters.
        Env = Data.define(:root, :identity, :options, :reporter)

        # @param tools [CLI::ToolRunner, nil] installs and pins the gems `init` added; nil leaves that to the
        #   caller (`aethorify new` does it after `init`)
        def initialize(root:, app_alias: nil, options: CLI::CommandOptions.defaults, io: $stdout, tools: nil)
          expanded = File.expand_path(root)
          @tools = tools
          @env = Env.new(
            root: expanded,
            identity: CLI::Identity.resolve(root: expanded, app_alias: app_alias),
            options: options,
            reporter: CLI::Reporter.for(io: io, options: options)
          )
          @gemfile_changed = false
        end

        attr_reader :gemfile_changed

        # @return [void]
        def call
          check_app
          run_adapters
          install_gems
          @env.reporter.ok(finish_message)
        end

        private

        def check_app
          raise Error, "not a Rails app (missing config/application.rb)" unless rails?

          unsupported = CLI::SupportedRails.new(@env.root).problem
          raise Error, unsupported if unsupported

          check_adapters
        end

        def check_adapters
          Capabilities.labels(@env.root)
        rescue Capabilities::Error => error
          raise Error, error.message
        end

        def run_adapters
          runs = AdapterRuns.new(@env, planned)
          Capabilities.active(runs.context).each { |adapter| runs.maybe_apply(adapter) }
          @gemfile_changed = runs.gemfile_changed
        end

        def install_gems
          return unless @tools && @gemfile_changed && !@env.options.dry_run?

          CLI::GemSetup.new(target: @env.root, tools: @tools, reporter: @env.reporter).call
        end

        # @return [Array<String>] the labels of the adapters to apply
        def planned
          root = @env.root
          return Capabilities.labels(root) if @env.options.force?

          CLI::Presence.missing(root, vars: @env.identity.vars)
        end

        def finish_message
          identity = @env.identity
          "#{finish_prefix}#{finish_scope} for #{identity.app_alias} (workspace #{identity.workspace_name})"
        end

        def finish_prefix
          @env.options.dry_run? ? "Dry-run complete" : "Init complete"
        end

        def finish_scope
          @env.options.force? ? " (force)" : ""
        end

        def rails?
          File.file?(File.join(@env.root, "config/application.rb"))
        end

        # Applies the planned adapters, one at a time, and reports each.
        class AdapterRuns
          # @param env [Env]
          # @param plan [Array<String>] the labels of the adapters to apply
          def initialize(env, plan)
            @env = env
            @plan = plan
            @gemfile_changed = false
          end

          attr_reader :gemfile_changed

          # @return [Apply::Context]
          def context
            options = @env.options
            @context ||= Apply::Context.new(
              root: @env.root,
              mode: options.dry_run? ? :dry_run : :apply,
              vars: @env.identity.vars
            )
          end

          # @param adapter [Capabilities::Adapter]
          # @return [void]
          def maybe_apply(adapter)
            label = adapter.label
            return leave_alone(adapter) unless @plan.include?(label)

            announce(label)
            run(adapter)
          end

          private

          # An adapter the app already has: nothing to apply, but what it keeps to say is still said.
          def leave_alone(adapter)
            reporter.capability_skipped(adapter.label)
            say_warnings(adapter, adapter.standing_warnings)
          end

          # What an adapter has to say: its warnings, and the groups of files it leaves alone, for the reporter
          # that lists them apart.
          def say_warnings(adapter, messages)
            messages.each { |message| reporter.warn(message) }
            reporter.holds(adapter.label, adapter.standing_holds)
          end

          def reporter
            @env.reporter
          end

          def announce(label)
            @env.options.force? ? reporter.capability_running_forced(label) : reporter.capability_running(label)
          end

          def run(adapter)
            return unless ready?(adapter)

            report = adapter.apply
            finish(report)
            say_warnings(adapter, adapter.warnings(report))
          end

          # @return [Boolean] false when a dry run only warns, see #waiting?
          # @raise [Error] when the adapter cannot apply
          def ready?(adapter)
            error = adapter.ready_error
            return true unless error
            return false if waiting?(adapter, error)

            raise Error, "#{adapter.label} not ready: #{error}"
          end

          # A dry run does not write what another planned capability adds, so an adapter that needs it
          # only warns.
          def waiting?(adapter, error)
            needed = adapter.ready_after[error]
            unless needed && @env.options.dry_run? && @plan.any? { |label| label.start_with?("#{needed}/") }
              return false
            end

            reporter.warn("Would apply #{adapter.label} after #{needed} (#{error})")
            true
          end

          def finish(report)
            raise Error, report.blocked_message unless report.success?

            reporter.report(report)
            @gemfile_changed ||= report.changed.any? do |outcome|
              %w[Gemfile Gemfile.lock].include?(outcome.relative_path)
            end
          end
        end
      end
    end
  end
end
