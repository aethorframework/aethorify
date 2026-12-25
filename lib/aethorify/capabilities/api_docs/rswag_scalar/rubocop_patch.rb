# frozen_string_literal: true

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagScalar
        # Appends to .rubocop.yml the RSpec exclude rswag's request specs need, and the staging and review environments.
        class RubocopPatch
          # What each block configures, found by its marker: the block is appended when the marker is
          # not in the file yet. The first block is there because RuboCop RSpec does not see rswag's
          # `path`/`get`/`response` as examples.
          BLOCKS = {
            "RSpec/EmptyExampleGroup" => <<~YAML,

              RSpec/EmptyExampleGroup:
                Exclude:
                  - spec/requests/**/*
            YAML
            "- staging" => <<~YAML,

              # Allow the staging and review environments used by CI and review apps.
              Rails/UnknownEnv:
                Environments:
                  - development
                  - test
                  - production
                  - staging
                  - review
            YAML
          }.freeze

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              BLOCKS.reduce(body) do |text, (marker, block)|
                text.include?(marker) ? text : append(text, block)
              end
            end

            private

            def append(body, block)
              body.sub(/\n*\z/, "\n") + block
            end
          end
        end
      end
    end
  end
end
