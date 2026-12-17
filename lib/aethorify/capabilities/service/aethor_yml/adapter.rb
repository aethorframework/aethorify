# frozen_string_literal: true

require_relative "../../adapter"
require_relative "api_block"
require_relative "validation"

module Aethorify
  module Capabilities
    module Service
      module AethorYml
        # The service capability with `aethor.yml`: the file that tells an Aethor orchestrator what the
        # service is and what it needs (https://schema.aethorframework.org/service/v1.json). `init` writes it
        # once, with the app's alias; from then on it is the operator's, except `spec.api`, which `init`
        # keeps in step with the API versions of the app (ApiBlock). It reports a file the schema rejects.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          FILE = "aethor.yml"
          DOCUMENTS = "swagger/v*/swagger.yaml"
          VERSION = %r{/v(\d+)/swagger\.yaml\z}
          # The version a service starts with, before its document is generated (ApiReference::FIRST).
          FIRST_VERSION = "v1"

          # The edit of `spec.api`: the versions that have a document, written when the file exists.
          #
          # @return [Hash{String => ApiBlock}]
          def patches
            {
              FILE => ApiBlock.new(versions),
            }
          end

          # @return [Array<String>] what the schema rejects in the file, as it is on disk. `init` says it on
          #   every run, also when `spec.api` is up to date and the adapter is left alone
          def standing_warnings
            return [] unless app.file?(FILE)

            Validation.errors(app.read(FILE)).map { |error| "#{FILE} #{error}" }
          end

          # @param report [Apply::Report]
          # @return [Array<String>]
          def warnings(report)
            super + standing_warnings
          end

          private

          # @return [Array<String>] the API versions with an OpenAPI document, oldest first: `%w[v1 v2]`. `v1`
          #   while none exists yet, as on the API reference page: `api_docs` writes that document in the same
          #   run, and `init` decides what to apply before it does.
          def versions
            found = documented_versions
            found.empty? ? [FIRST_VERSION] : found
          end

          # @return [Array<String>] the versions whose document is on disk, oldest first
          def documented_versions
            Dir.glob(File.join(context.root, DOCUMENTS))
              .filter_map { |path| path[VERSION, 1]&.to_i }
              .sort
              .map { |number| "v#{number}" }
          end
        end
      end
    end
  end
end
