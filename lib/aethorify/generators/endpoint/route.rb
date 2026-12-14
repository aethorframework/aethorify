# frozen_string_literal: true

require_relative "actions"
require_relative "namespace_blocks"

module Aethorify
  module Generators
    module Endpoint
      # The `resources` line of a resource in config/routes.rb, inside the `namespace` blocks of its API
      # version (`namespace :v1 do`). The same resource may be routed in several versions, so each question
      # is asked of the innermost block only.
      class Route
        RESOURCES_ROUTE = /^[ \t]*resources :%<name>s\b(?<options>[^\n]*)$/

        # @param plural_file_name [String] `orders`
        # @param actions [Array<String>] the actions to route
        # @param namespaces [Array<String>] the blocks it goes in, outermost first: `%w[v1]`, `%w[v1 admin]`
        def initialize(plural_file_name, actions, namespaces = [])
          @plural_file_name = plural_file_name
          @actions = actions
          @namespaces = namespaces
        end

        # The line to add when the namespace has none for the resource; nil when it has one or there are no
        # actions. Rails' `route` helper puts it in the namespace, and creates the namespace if it is missing.
        def added(current)
          return if @actions.empty? || routed?(current)

          "resources :#{@plural_file_name}, only: #{Actions.only_source(@actions)}"
        end

        # Adds the actions to the `only:` list of the `resources` line the namespace has; without an `only:`
        # list, all actions are routed.
        # @return [String, nil] routes.rb with the line extended, or nil when there is nothing to change
        def extension(current)
          blocks = NamespaceBlocks.new(current, @namespaces)
          line = blocks.inside&.slice(pattern)
          listed = line && Actions.listed(line)
          return unless listed && (@actions - listed).any?

          blocks.replace(line, Actions.relist(line, listed | @actions))
        end

        private

        def routed?(current)
          NamespaceBlocks.new(current, @namespaces).inside&.match?(pattern)
        end

        def pattern
          Regexp.new(format(RESOURCES_ROUTE.source, name: Regexp.escape(@plural_file_name)))
        end
      end
    end
  end
end
