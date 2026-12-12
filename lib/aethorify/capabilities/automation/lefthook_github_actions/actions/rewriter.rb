# frozen_string_literal: true

require_relative "candidate"

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        module Actions
          # Rewrites GitHub Actions version pins in a workflow body.
          #
          # Scopes:
          # - +:update+ moves dotted pins (`@v4.2.2`) to the newest release of the same major.
          #   Floating pins (`@v4`) already follow their major and are left alone.
          # - +:upgrade+ moves floating pins to the newest major and dotted pins to the newest
          #   release overall. Known-breaking bumps are soft-skipped.
          #
          # SHA pins are never touched.
          class Rewriter
            # Mutable rewrite pass over one workflow body.
            class Pass
              def initialize(workflow_body, latest, scope)
                @workflow_body = workflow_body
                @latest = latest
                @scope = scope
                @changes = []
              end

              attr_reader :changes

              def rewrite(line)
                candidate = Capabilities::Automation::LefthookGithubActions::Actions::Candidate.parse(line)
                return line unless candidate && !skipped?(candidate)

                outcome = candidate.resolve(target_for(candidate), @workflow_body)
                @changes.concat(outcome.changes)
                outcome.line
              end

              private

              def skipped?(candidate)
                @scope == :update && candidate.floating?
              end

              def target_for(candidate)
                @scope == :update ? candidate.update_target(@latest) : candidate.upgrade_target(@latest)
              end
            end

            class << self
              # @param body [String]
              # @param latest [Capabilities::Automation::LefthookGithubActions::Actions::Latest]
              # @param scope [Symbol] +:update+ or +:upgrade+
              # @return [Array(String, Array<Capabilities::Automation::LefthookGithubActions::Actions::Candidate::Change>)]
              def apply(body, latest:, scope: :upgrade)
                pass = Pass.new(body, latest, scope)
                rewritten = body.each_line.map { |line| pass.rewrite(line) }.join
                [rewritten, pass.changes]
              end
            end
          end
        end
      end
    end
  end
end
