# frozen_string_literal: true

require_relative "../../../aethorify/generators/endpoint/api_version"
require_relative "../../../aethorify/generators/endpoint/app"

module Aethor
  module Generators
    # Documents the actions of a controller that has no model: an rswag request spec with one
    # request per action. Run it after `rails g controller` (`aethorify g page` does both). The name starts with
    # the API version of the controller (`v1/health`), which is also the folder of the spec and the first
    # segment of the path.
    class PageGenerator < Rails::Generators::NamedBase
      # The API versions, which decide the OpenAPI document of the spec.
      ApiVersion = Aethorify::Generators::Endpoint::ApiVersion
      source_root File.expand_path("templates", __dir__)

      argument :actions, type: :array, default: [], banner: "action action"

      def create_request_spec
        return if actions.empty?

        template("page_spec.rb", File.join("spec/requests", class_path, "#{file_name}_spec.rb"), skip: true)
      end

      private

      def route_path(action)
        File.join("", *class_path, file_name, action)
      end

      # The rswag metadata that sends the spec to the OpenAPI document of its version, when it is not the first
      # and swagger_helper.rb does not send each spec by its folder.
      def document_metadata
        version = class_path.first.to_s
        return unless version.match?(ApiVersion::FORMAT)

        unless Aethorify::Generators::Endpoint::App.new(destination_root).versioned_documents?
          ApiVersion.metadata(version)
        end
      end
    end
  end
end
