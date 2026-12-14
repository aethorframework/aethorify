# frozen_string_literal: true

require_relative "../../adapter"
require_relative "../../../apply/template_body"

module Aethorify
  module Capabilities
    module Guides
      module Agents
        # The guides capability for coding agents and people: AGENTS.md, the docs under docs/ it points
        # to (architecture, standards, workflows), and the README.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # How the README of `rails new` starts.
          RAILS_README = "# README\n\nThis README would normally document"
          README = "README.md"
          # The files earlier aethorify releases wrote under doc/, and where what the operator wrote in
          # them goes now. An unchanged copy is removed by `init`; a changed one stays.
          MOVED = {
            "doc/standards.md" => "move your rules into section 9 of docs/agents/standards.md",
            "doc/architecture.md" => "move what you wrote into docs/architecture.md",
            "doc/context.md" => "plans/ and docs/workflows/finishing-a-task.md replace it",
          }.freeze

          # @param report [Apply::Report]
          # @return [Array<String>] the doc/ files `init` left in the app, with where their content goes
          def warnings(report)
            super + MOVED.select { |relative, _| app.file?(relative) }.map do |relative, advice|
              "#{relative} is no longer used: #{advice}, then delete it"
            end
          end

          private

          def extra_outcomes
            [readme_outcome]
          end

          # The README Rails writes is a stub; replace it (or write one when there is none). A README the
          # operator wrote is never touched.
          def readme_outcome
            if app.file?(README) && !app.read(README).start_with?(RAILS_README)
              return Apply::PathOutcome.skipped(README)
            end

            body = Apply::TemplateBody.read(manifest.template("README.md.erb"), vars: context.vars)
            app.write(README, body)
          end
        end
      end
    end
  end
end
