# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        module Actions
          # Soft-skips GitHub Actions major bumps with known breaking behavior.
          module Breaking
            # Inputs shared by soft-skip heuristics for one action bump.
            Probe = Data.define(:action, :to_major, :workflow_body)

            module_function

            # @param action [String] owner/name (no @ref)
            # @param to_major [Integer]
            # @param workflow_body [String]
            # @return [String, nil] human reason to soft-skip, or nil to allow bump
            def soft_skip?(action:, to_major:, workflow_body:)
              probe = Probe.new(action:, to_major:, workflow_body:)
              checkout_privileged_fork_risk(probe) || setup_buildx_deprecated_install(probe)
            end

            def checkout_privileged_fork_risk(probe)
              to_major = probe.to_major
              return unless probe.action == "actions/checkout" && to_major >= 7
              return unless probe.workflow_body.match?(/\bpull_request_target\b|\bworkflow_run\b/)

              "actions/checkout@v#{to_major} changes fork PR checkout defaults under " \
                "pull_request_target/workflow_run — review before bumping"
            end
            private_class_method :checkout_privileged_fork_risk

            def setup_buildx_deprecated_install(probe)
              to_major = probe.to_major
              return unless probe.action == "docker/setup-buildx-action" && to_major >= 4
              return unless probe.workflow_body.match?(/uses:\s*docker\/setup-buildx-action@v\d+[\s\S]*?\binstall\s*:/)

              "docker/setup-buildx-action@v#{to_major} removed deprecated install input — drop install: before bumping"
            end
            private_class_method :setup_buildx_deprecated_install
          end
        end
      end
    end
  end
end
