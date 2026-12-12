# frozen_string_literal: true

require_relative "../apply/applicator"
require_relative "../apply/body_apply"
require_relative "contract"
require_relative "../apply/report"
require_relative "workflow_pins_patch"

module Aethorify
  module Standardize
    # Managed GitHub Actions files for the `deploy` domain of `aethorify init` (L0 verify + L1 image).
    #
    # When another workflow already runs Brakeman (the `ci.yml` Rails generates), `verify.yml` is
    # reduced to lint and tests so the security scan does not run twice.
    class DeployApply
      PROD_DOCKERFILE = "Dockerfile"
      WORKFLOWS_DIR = ".github/workflows"

      def initialize(context)
        @context = context
        @foreign_workflows = false
      end

      attr_reader :foreign_workflows

      # @return [Symbol, nil]
      def ready_error
        return :missing_dockerfile unless File.file?(dockerfile_path)

        nil
      end

      # @return [Apply::Report]
      def report
        @foreign_workflows = extra_workflows?
        files = Apply::Applicator.apply(security_context, Contract.operations_for(:deploy))
        Apply::Report.new(outcomes: files.outcomes + foreign_pin_outcomes)
      end

      private

      def dockerfile_path
        File.join(@context.root, PROD_DOCKERFILE)
      end

      # The workflows Rails (or the operator) wrote get the action majors of the templates.
      def foreign_pin_outcomes
        foreign_workflow_names.map do |name|
          relative = File.join(WORKFLOWS_DIR, name)
          Apply::BodyApply.call(
            @context,
            relative,
            WorkflowPinsPatch.apply(File.read(File.join(@context.root, relative))),
          )
        end
      end

      def security_context
        @context.with(vars: @context.vars.merge(security: !security_scan_elsewhere?))
      end

      def security_scan_elsewhere?
        foreign_workflow_names.any? { |name| File.read(File.join(workflows_path, name)).match?(/brakeman/i) }
      end

      def extra_workflows?
        foreign_workflow_names.any?
      end

      def foreign_workflow_names
        managed = Contract.operations_for(:deploy).map { |operation| File.basename(operation.relative_path) }
        workflow_names - managed
      end

      def workflows_path
        File.join(@context.root, WORKFLOWS_DIR)
      end

      def workflow_names
        dir = workflows_path
        return [] unless File.directory?(dir)

        Dir.children(dir).select { |name| name.end_with?(".yml", ".yaml") }
      end
    end
  end
end
