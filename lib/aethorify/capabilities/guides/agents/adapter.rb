# frozen_string_literal: true

require_relative "../../adapter"
require_relative "../../../apply/template_body"

module Aethorify
  module Capabilities
    module Guides
      module Agents
        # The guides capability for coding agents and people: AGENTS.md, the docs under doc/ it points
        # to, and the README.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # How the README of `rails new` starts.
          RAILS_README = "# README\n\nThis README would normally document"
          README = "README.md"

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
