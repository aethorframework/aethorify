# frozen_string_literal: true

require_relative "../../adapter"
require_relative "workflow_pins_patch"

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        # The automation capability with Lefthook and GitHub Actions: the git hooks, the workflow that
        # verifies every change (L0) and the one that builds the production image (L1).
        #
        # When another workflow already runs Brakeman (the `ci.yml` Rails generates), `verify.yml` is
        # reduced to lint and tests so the security scan does not run twice.
        class Adapter < Capabilities::Adapter
          # The files whose change needs the git hooks installed again.
          HOOKS = ["lefthook.yml", GEMFILE].freeze
          MANIFEST = Manifest.load(__dir__)
          PROD_DOCKERFILE = "Dockerfile"
          WORKFLOWS_DIR = ".github/workflows"

          # @return [Symbol, nil]
          def ready_error
            super || (:missing_dockerfile unless app.file?(PROD_DOCKERFILE))
          end

          # @return [Hash{Symbol => String}]
          def ready_after
            { missing_dockerfile: "container" }
          end

          # @param report [Apply::Report]
          # @return [Array<String>]
          def warnings(report)
            changed = report.changed.map(&:relative_path)
            super + (changed.intersect?(hooks) ? ["Run: bundle exec lefthook install -f"] : [])
          end

          private

          def hooks
            HOOKS
          end

          def file_context
            context.with(vars: context.vars.merge(security: !security_scan_elsewhere?))
          end

          # The workflows Rails (or the operator) wrote get the action majors of the templates.
          def extra_outcomes
            foreign_workflows.map { |relative| app.rewrite(relative, WorkflowPinsPatch) }
          end

          def security_scan_elsewhere?
            foreign_workflows.any? { |relative| app.read(relative).match?(/brakeman/i) }
          end

          def foreign_workflows
            managed = manifest.files.map(&:path)
            workflows - managed
          end

          def workflows
            dir = app.path(WORKFLOWS_DIR)
            return [] unless File.directory?(dir)

            Dir
              .children(dir)
              .select { |name| name.end_with?(".yml", ".yaml") }
              .map { |name| File.join(WORKFLOWS_DIR, name) }
          end
        end
      end
    end
  end
end
