# frozen_string_literal: true

require "rails/railtie"

module Aethorify
  # Wires aethorify into a Rails app that has `gem "aethorify"` in its Gemfile: the JSON:API media
  # type, the Dry::Validation extension operations use, and the `aethor:endpoint` and `aethor:page`
  # generators (found in the gem's `lib/generators/`).
  class Railtie < Rails::Railtie
    MEDIA_TYPE = "application/vnd.api+json"

    # Accept JSON:API request bodies (`Content-Type: application/vnd.api+json`) like JSON.
    initializer "aethorify.json_api_media_type" do
      Mime::Type.register(MEDIA_TYPE, :jsonapi) unless Mime[:jsonapi]
      ActionDispatch::Request.parameter_parsers[:jsonapi] = ActionDispatch::Request.parameter_parsers.fetch(:json)
    end

    # In tests, `response.parsed_body` decodes JSON:API responses, and `as: :jsonapi` encodes request bodies.
    initializer "aethorify.json_api_test_encoder" do
      ActiveSupport.on_load(:action_dispatch_integration_test) do
        ActionDispatch::IntegrationTest.register_encoder(
          :jsonapi,
          param_encoder: ->(params) { params.to_json },
          response_parser: ->(body) { JSON.parse(body) },
        )
      end
    end

    # `result.to_monad` turns a validation result into Success or Failure; Aethorify::Operation#validate uses it.
    initializer "aethorify.dry_validation_monads" do
      require "dry/validation"
      Dry::Validation.load_extensions(:monads)
    end
  end
end
