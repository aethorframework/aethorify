# frozen_string_literal: true

module Aethorify
  module CLI
    module Commands
      class Generate
        # The `VERB PATH` of `aethorify g endpoint`, e.g. `post orders` or `get orders/:id`.
        class EndpointRoute
          # Raised when the verb and the path do not name an action.
          class Error < StandardError
          end

          ACTIONS = {
            %w[get collection] => "index",
            %w[get member] => "show",
            %w[post collection] => "create",
            %w[patch member] => "update",
            %w[put member] => "update",
            %w[delete member] => "destroy",
          }.freeze
          MEMBER = %r{\A(?<resource>\w+)/:id\z}
          USAGE = "usage: aethorify g endpoint VERB PATH [field:type ...], e.g. post orders"

          # @param verb [String, nil]
          # @param path [String, nil]
          def initialize(verb, path)
            raise Error, USAGE unless verb && path

            @verb = verb.downcase
            @path = path
          end

          # @return [String] the plural name of the resource, e.g. `orders`
          def resource
            @path[MEMBER, :resource] || @path
          end

          # @return [String] `index`, `show`, `create`, `update` or `destroy`
          def action
            ACTIONS.fetch([@verb, kind]) do
              raise Error, "no action for `#{@verb} #{@path}` (use get|post PATH or get|patch|put|delete PATH/:id)"
            end
          end

          private

          def kind
            @path.match?(MEMBER) ? "member" : "collection"
          end
        end
      end
    end
  end
end
