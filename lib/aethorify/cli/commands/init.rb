# frozen_string_literal: true

require_relative "../command_options"
require_relative "../gem_setup"
require_relative "../supported_rails"
require_relative "../identity"
require_relative "../presence"
require_relative "../reporter"
require_relative "../../standardize/apply_context"
require_relative "../../standardize/context_apply"
require_relative "../../standardize/deploy_apply"
require_relative "../../standardize/docs_apply"
require_relative "../../standardize/hooks_apply"
require_relative "../../standardize/ruby_apply"
require_relative "../../standardize/scaffold_apply"

module Aethorify
  module CLI
    module Commands
      # Applies the full MS standardize suite (`aethorify init`).
      # With `scope: :force`, re-runs every domain even when already present (latest
      # templates/patches). Files marked `skip_existing` are still not overwritten;
      # surgical patches (e.g. Reek exclude_paths) still run.
      class Init
        DOMAINS = CLI::Presence::ALL
        RUNNERS = {
          scaffold: :scaffold,
          ruby: :ruby,
          hooks: :hooks,
          context: :context,
          docs: :docs,
          deploy: :deploy
        }.freeze

        # Raised when the checkout is not a Rails app or a domain cannot apply.
        class Error < StandardError
        end

        # Immutable inputs shared across domain applies.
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
            reporter: CLI::Reporter.new(io: io, options: options)
          )
          @plan = []
          @gemfile_changed = false
        end

        attr_reader :gemfile_changed

        # @return [void]
        def call
          check_app
          run_domains
          install_gems
          @env.reporter.ok(finish_message)
        end

        private

        def check_app
          raise Error, "not a Rails app (missing config/application.rb)" unless rails?

          unsupported = CLI::SupportedRails.new(@env.root).problem
          raise Error, unsupported if unsupported
        end

        def run_domains
          @plan = planned_domains
          runs = DomainRuns.new(@env, @plan)
          DOMAINS.each { |domain| maybe_apply(runs, domain) }
          @gemfile_changed = runs.gemfile_changed
        end

        def install_gems
          return unless @tools && @gemfile_changed && !@env.options.dry_run?

          CLI::GemSetup.new(target: @env.root, tools: @tools, reporter: @env.reporter).call
        end

        def planned_domains
          options = @env.options
          options.force? ? DOMAINS.dup : CLI::Presence.missing_domains(@env.root, vars: @env.identity.vars)
        end

        def maybe_apply(runs, domain)
          if @plan.include?(domain)
            announce_run(domain)
            runs.public_send(RUNNERS.fetch(domain))
          else
            @env.reporter.domain_skipped(domain)
          end
        end

        def announce_run(domain)
          reporter = @env.reporter
          return reporter.domain_running_forced(domain) if @env.options.force?

          reporter.domain_running(domain)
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

        # Per-domain apply steps for {Init}.
        class DomainRuns
          def initialize(env, plan)
            @env = env
            @plan = plan
            @apply_context = nil
            @gemfile_changed = false
          end

          attr_reader :gemfile_changed

          def scaffold = finish_ready(Standardize::ScaffoldApply.new(ctx), :scaffold)
          def context = finish_ready(Standardize::ContextApply.new(ctx), :context)

          def ruby
            apply = Standardize::RubyApply.new(ctx)
            finish_ready(apply, :ruby)
            apply.hardcoded_hits.each { |path| @env.reporter.warn("Hardcoded Ruby pin in #{path}") }
          end

          def hooks
            apply = Standardize::HooksApply.new(ctx)
            raise Error, "missing Gemfile" unless apply.gemfile?

            finish_hooks(apply)
          end

          def docs
            apply = Standardize::DocsApply.new(ctx)
            finish_ready(apply, :docs)
            return unless apply.root_occupied

            @env.reporter.warn("Root route is occupied; docs mount may need manual routes edit")
          end

          def deploy
            apply = Standardize::DeployApply.new(ctx)
            return if soft_skip_deploy?(apply)

            error = apply.ready_error
            raise Error, "deploy not ready: #{error}" if error

            finish_report(apply.report)
          end

          private

          def finish_hooks(apply)
            report = apply.report
            finish_report(report)
            apply.chmod_helpers unless @env.options.dry_run?
            @env.reporter.warn("Run: bundle exec lefthook install -f") if report.changed.any?
          end

          def soft_skip_deploy?(apply)
            return false unless apply.ready_error == :missing_dockerfile
            return false unless @env.options.dry_run? && @plan.include?(:scaffold)

            @env.reporter.warn("Would apply deploy after scaffold creates Dockerfile")
            true
          end

          def finish_ready(apply, domain)
            ready = apply.ready_error
            raise Error, "#{domain} not ready: #{ready}" if ready

            finish_report(apply.report)
          end

          def finish_report(report)
            raise Error, report.blocked_message unless report.success?

            @env.reporter.report(report)
            @gemfile_changed ||= report.changed.any? do |outcome|
              %w[Gemfile Gemfile.lock].include?(outcome.relative_path)
            end
          end

          def ctx
            options = @env.options
            @apply_context ||= Standardize::ApplyContext.new(
              root: @env.root,
              mode: options.dry_run? ? :dry_run : :apply,
              vars: @env.identity.vars
            )
          end
        end
      end
    end
  end
end
