# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Automation
      module LefthookGithubActions
        # Moves the floating major pins (`uses: actions/checkout@v6`) of the workflows `init` does not
        # own, such as the `ci.yml` Rails generates, up to the major this adapter's templates use for the
        # same action, so a new app does not start with older actions than its own `verify.yml`. Pins
        # already at or above that major, dotted pins (`@v6.1.0`) and SHA pins are left as they are.
        class WorkflowPinsPatch
          FLOATING = %r{(?<head>uses:\s*["']?)(?<action>[\w.-]+/[\w.-]+)@v(?<major>\d+)(?=["']?\s*(?:#|$))}
          TEMPLATES = File.join(__dir__, "templates", "workflows")

          # One floating pin found in a workflow.
          Pin = Data.define(:head, :action, :major) do
            # @param majors [Hash{String => Integer}] action => the major the templates pin
            # @return [String, nil] the pin moved to the templates' major, nil when it stays
            def bumped(majors)
              wanted = majors.fetch(action, 0)
              "#{head}#{action}@v#{wanted}" if wanted > major.to_i
            end
          end

          class << self
            # @param body [String] a workflow
            # @return [String]
            def apply(body)
              body.gsub(FLOATING) { |text| pin(Regexp.last_match).bumped(MAJORS) || text }
            end

            # @return [Hash{String => Integer}] action => the major the templates pin
            def template_majors
              MAJORS
            end

            private

            def pin(match)
              Pin.new(**match.named_captures(symbolize_names: true))
            end

            def read_majors
              pins = Dir[File.join(TEMPLATES, "*")].flat_map { |path| File.read(path).scan(FLOATING) }
              pins.each_with_object({}) do |(_head, action, major), majors|
                majors[action] = [majors.fetch(action, 0), major.to_i].max
              end
            end
          end

          MAJORS = read_majors.freeze
        end
      end
    end
  end
end
