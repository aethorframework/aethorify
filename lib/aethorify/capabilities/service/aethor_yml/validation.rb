# frozen_string_literal: true

require "json"
require "json_schemer"
require "yaml"

module Aethorify
  module Capabilities
    module Service
      module AethorYml
        # Checks an `aethor.yml` against the service manifest schema, the copy of `service/v1.json` of
        # `aethorframework/schema` that ships in schema/ (so it works offline).
        module Validation
          SCHEMA = File.join(__dir__, "schema", "service-v1.json")
          SCHEMER = JSONSchemer.schema(JSON.parse(File.read(SCHEMA)))

          module_function

          # @param body [String] the file
          # @return [Array<String>] one line per problem, each `<where>: <what>`; empty when it is valid
          def errors(body)
            SCHEMER.validate(YAML.safe_load(body)).map { |error| describe(error) }
          rescue Psych::Exception => error
            ["/: not valid YAML (#{error.message.lines.first.strip})"]
          end

          # @param error [Hash] one entry of the validator's output
          # @return [String]
          def describe(error)
            pointer = error["data_pointer"]
            "#{pointer.empty? ? "/" : pointer}: #{error["error"]}"
          end
        end
      end
    end
  end
end
