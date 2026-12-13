# frozen_string_literal: true

require "pathname"
require_relative "latest"
require_relative "rewriter"
require_relative "../../../../apply/context"
require_relative "../../../../apply/path_outcome"
require_relative "../../../../apply/report"

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        module Actions
          # Scans app workflows and rewrites GitHub Actions version pins (see {ActionsRewriter}).
          class Apply
            WORKFLOW_GLOB = ".github/workflows/*.{yml,yaml}"

            # Workflow rewrite outcome: standardize report plus change rows.
            Result = Data.define(:report, :changes)

            # @param scope [Symbol] +:update+ (same major) or +:upgrade+ (newest stable)
            def initialize(
              apply_context,
              latest: Capabilities::Automation::LefthookGithubActions::Actions::Latest.new,
              scope: :upgrade
            )
              @ctx = apply_context
              @latest = latest
              @scope = scope
            end

            # @return [String, nil]
            def ready_error
              return if Dir.exist?(File.join(@ctx.root, ".github", "workflows"))

              "missing_workflows (.github/workflows)"
            end

            # @return [Result]
            def apply
              pairs = workflow_paths.map { |absolute| apply_workflow(absolute) }
              Result.new(
                report: Aethorify::Apply::Report.new(outcomes: pairs.map(&:first)),
                changes: pairs.flat_map(&:last)
              )
            end

            private

            def apply_workflow(absolute)
              body = File.read(absolute)
              rewritten, changes = Capabilities::Automation::LefthookGithubActions::Actions::Rewriter.apply(
                body,
                latest: @latest,
                scope: @scope,
              )
              [write_outcome(absolute, body, rewritten), changes]
            end

            def write_outcome(absolute, original, rewritten)
              changed = rewritten != original
              @ctx.persist { File.write(absolute, rewritten) } if changed
              Aethorify::Apply::PathOutcome.public_send(changed ? :changed : :skipped, relative_path(absolute))
            end

            def relative_path(absolute)
              Pathname.new(absolute).relative_path_from(Pathname.new(@ctx.root)).to_s
            end

            def workflow_paths
              Dir.glob(File.join(@ctx.root, WORKFLOW_GLOB)).sort
            end
          end
        end
      end
    end
  end
end
