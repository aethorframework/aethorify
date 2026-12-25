# frozen_string_literal: true

require_relative "breaking"

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        module Actions
          # One `uses:` line pinned to a release tag (`@vN` or `@vN.M.P`) that may be rewritten.
          # SHA pins and local actions never become candidates.
          Candidate = Data.define(:line, :action, :current) do
            # Captures owner/name (optional /path) and the `vX[.Y[.Z]]` version, not SHAs.
            # Allows the usual workflow list form (`- uses: …`).
            uses_line = %r{
              ^\s*-?\s*uses:\s+
              ((?:\./)?[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)?)
              @v(\d+(?:\.\d+)*)(?=\s|\z)
            }x
            const_set(:USES_LINE, uses_line)

            # One pin rewrite decision (bumped, soft-skipped, or unresolved).
            # +from+ and +to+ are version arrays such as `[4]` or `[4, 2, 2]`.
            const_set(:Change, Data.define(:action, :from, :to, :status, :reason) do
              def from_major
                from.first
              end

              def to_major
                to&.first
              end

              def bumped_message
                "#{action}: v#{from.join(".")} → v#{to.join(".")}"
              end

              def warning_message
                "#{action}: #{reason}"
              end
            end)

            # Result of resolving one candidate: the changes to report and the line to keep.
            const_set(:Outcome, Data.define(:changes, :line))

            class << self
              # @param line [String]
              # @return [Capabilities::Automation::LefthookGithubActions::Actions::Candidate, nil] nil for lines that
              #   are not remote, release-pinned actions
              def parse(line)
                match = line.match(Capabilities::Automation::LefthookGithubActions::Actions::Candidate::USES_LINE)
                return unless match

                reference, version = match.captures
                return if reference.start_with?("./")

                new(
                  line:,
                  action: reference.split("/").first(2).join("/"),
                  current: version.split(".").map(&:to_i),
                )
              end
            end

            def floating?
              current.size == 1
            end

            def major
              current.first
            end

            # @return [Array<Integer>, nil] newest release of the same major
            def update_target(latest)
              same_shape(latest).select { |version| version.first == major }.max
            end

            # @return [Array<Integer>, nil] newest major for floating pins, newest release otherwise
            def upgrade_target(latest)
              return same_shape(latest).max unless floating?

              newest = latest.major_for(action)
              newest && [newest]
            end

            # @param target [Array<Integer>, nil]
            # @param workflow_body [String]
            # @return [Outcome]
            def resolve(target, workflow_body)
              return unresolved unless target
              return keep unless (target <=> current).positive?

              reason = breaking_reason(target, workflow_body)
              return outcome(change(:soft_skipped, target, reason), line) if reason

              outcome(change(:bumped, target), rewrite(target))
            end

            private

            def same_shape(latest)
              size = current.size
              latest.versions_for(action).select { |version| version.size == size }
            end

            def breaking_reason(target, workflow_body)
              to_major = target.first
              return unless to_major > major

              Capabilities::Automation::LefthookGithubActions::Actions::Breaking.soft_skip?(
                action:,
                to_major:,
                workflow_body:
              )
            end

            def keep
              self.class::Outcome.new([], line)
            end

            def unresolved
              outcome(change(:unresolved, nil, "could not resolve latest version for #{action}"), line)
            end

            def outcome(change, kept_line)
              self.class::Outcome.new([change], kept_line)
            end

            def rewrite(target)
              line.sub(/@v#{Regexp.escape(current.join("."))}(?=\s|\z)/, "@v#{target.join(".")}")
            end

            def change(status, target, reason = nil)
              self.class::Change.new(action:, from: current, to: target, status:, reason:)
            end
          end
        end
      end
    end
  end
end
