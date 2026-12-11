# frozen_string_literal: true

require "active_support/concern"

module Aethorify
  # JSON:API (https://jsonapi.org/format/) responses and errors for controllers. `aethorify init`
  # includes it in `ApplicationController`.
  module JsonApi
    extend ActiveSupport::Concern

    MEDIA_TYPE = "application/vnd.api+json"

    # JSON:API error objects.
    module Errors
      module_function

      # @param status [Symbol] e.g. `:not_found`
      # @return [Hash] `status`, `title`, and `detail` and `source` when given
      def build(status, detail: nil, pointer: nil)
        code = Rack::Utils::SYMBOL_TO_STATUS_CODE.fetch(status)
        {
          status: code.to_s,
          title: Rack::Utils::HTTP_STATUS_CODES.fetch(code),
          detail: detail,
          source: pointer && { pointer: pointer },
        }.compact
      end

      # One 422 error per failed rule of a Dry::Validation contract.
      def from_contract(errors)
        errors.map { |error| build(:unprocessable_content, detail: error.text, pointer: "/#{error.path.join("/")}") }
      end

      # One 422 error per invalid attribute of an Active Record model.
      def from_record(record)
        record.errors.map do |error|
          build(:unprocessable_content, detail: error.full_message, pointer: "/data/attributes/#{error.attribute}")
        end
      end
    end

    included do
      rescue_from StandardError, with: :render_internal_server_error unless Rails.env.test?
      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActiveRecord::RecordInvalid, with: :render_record_invalid
      rescue_from ActionController::ParameterMissing, with: :render_parameter_missing
    end

    private

    # @param blueprint [Class] a blueprint that inherits from Aethorify::Blueprint
    def render_jsonapi(blueprint, resource, status: :ok)
      render json: blueprint.render(resource, root: :data), status: status, content_type: MEDIA_TYPE
    end

    # Validates the request body with a Dry::Validation contract.
    #
    # @return [Hash, nil] the validated attributes, or nil after rendering a 422
    def validated_attributes(contract)
      contract.new.call(params.to_unsafe_h).to_monad.either(
        ->(valid) { valid.to_h.dig(:data, :attributes) },
        lambda do |invalid|
          render_errors(Errors.from_contract(invalid.errors), status: :unprocessable_content)
          nil
        end,
      )
    end

    # Renders the result of an operation (see Aethorify::Operation): the resource, or its Failure.
    def render_result(result, blueprint, status: :ok)
      result.either(
        ->(resource) { render_jsonapi(blueprint, resource, status: status) },
        ->(failure) { render_failure(failure) },
      )
    end

    # Maps the Failure of an operation to an HTTP response:
    #   :not_found          -> 404
    #   [:invalid, errors]  -> 422, with the errors of a Dry::Validation contract
    # Any other Failure raises, and the fallback in `included` renders a 500.
    def render_failure(failure)
      case failure
      in :not_found then render_not_found(nil)
      in [:invalid, errors] then render_errors(Errors.from_contract(errors), status: :unprocessable_content)
      else raise ArgumentError, "no HTTP response for failure #{failure.inspect}"
      end
    end

    def render_errors(errors, status:)
      render json: { errors: errors }, status: status, content_type: MEDIA_TYPE
    end

    def render_not_found(_exception)
      render_errors([Errors.build(:not_found)], status: :not_found)
    end

    def render_record_invalid(exception)
      render_errors(Errors.from_record(exception.record), status: :unprocessable_content)
    end

    def render_parameter_missing(exception)
      render_errors([Errors.build(:bad_request, detail: exception.message)], status: :bad_request)
    end

    def render_internal_server_error(_exception)
      render_errors([Errors.build(:internal_server_error)], status: :internal_server_error)
    end
  end
end
