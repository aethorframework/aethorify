# frozen_string_literal: true

require_relative "actions"

module Aethorify
  module Generators
    module Endpoint
      # The `resources` line of a resource in config/routes.rb.
      class Route
        RESOURCES_ROUTE = /^[ \t]*resources :%<name>s\b(?<options>[^\n]*)$/

        def initialize(plural_file_name, actions)
          @plural_file_name = plural_file_name
          @actions = actions
        end

        # The line to add when routes.rb has none for the resource; nil when it has one or there are no actions.
        def added(current)
          return if @actions.empty? || current.match?(pattern)

          "resources :#{@plural_file_name}, only: #{Actions.only_source(@actions)}"
        end

        # Adds the actions to the `only:` list of an existing `resources` line; without one, all actions are routed.
        # @return [Array(String, String), nil] the line and its replacement, or nil when there is nothing to change
        def extension(current)
          line = current[pattern].to_s
          listed = Actions.listed(line)
          return unless listed && (@actions - listed).any?

          [line, Actions.relist(line, listed | @actions)]
        end

        private

        def pattern
          Regexp.new(format(RESOURCES_ROUTE.source, name: Regexp.escape(@plural_file_name)))
        end
      end
    end
  end
end
