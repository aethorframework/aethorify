# frozen_string_literal: true

module Aethor
  module Generators
    # Documents the actions of a controller that has no model: an rswag request spec with one
    # request per action. Run it after `rails g controller` (`aethorify g page` does both).
    class PageGenerator < Rails::Generators::NamedBase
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
    end
  end
end
