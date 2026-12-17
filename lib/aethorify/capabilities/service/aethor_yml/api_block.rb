# frozen_string_literal: true

require_relative "yaml_block"

module Aethorify
  module Capabilities
    module Service
      module AethorYml
        # Writes `spec.api` of `aethor.yml`: the API versions the app serves, `versions` (one name and
        # OpenAPI path each, oldest first) and `openapi` (the newest). It edits the text, so the rest of
        # the file and its comments stay as the operator wrote them, and it touches only `openapi` and
        # `versions` under `api`. An app with one version gets `openapi` alone. Without versions, or
        # without a `spec:` block, it changes nothing.
        class ApiBlock
          DOCUMENT = "/api-docs/%<version>s/swagger.yaml"
          OWN_KEYS = /\A\s*(openapi|versions):/

          # @param versions [Array<String>] the API versions with a document, oldest first: `%w[v1 v2]`
          def initialize(versions)
            @versions = versions
          end

          # @param body [String] the app's `aethor.yml`
          # @return [String] the file with its `spec.api` in step with the versions
          def apply(body)
            return body if @versions.empty?

            document = YamlBlock.document(body)
            document.find("spec", 0)&.put("api", OWN_KEYS) { |indent, unit| entries(indent, unit) }
            document.to_s
          end

          private

          def entries(indent, unit)
            [
              "#{indent}openapi: #{document(@versions.last)}\n",
              *versions_lines(indent, unit),
            ]
          end

          def versions_lines(indent, unit)
            return [] if @versions.one?

            item = indent + unit
            ["#{indent}versions:\n"] + @versions.flat_map do |version|
              [
                "#{item}- name: #{version}\n",
                "#{item}  openapi: #{document(version)}\n",
              ]
            end
          end

          def document(version)
            format(DOCUMENT, version:)
          end
        end
      end
    end
  end
end
