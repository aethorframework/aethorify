# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The actions `aethor:endpoint` can expose.
      module Actions
        ALL = %w[index show create update destroy].freeze
        WITH_CONTRACT = %w[create update].freeze

        # The `only:` option of a `resources` line, as `%i[...]` or `[...]`.
        ONLY = /,\s*only:\s*(?:%i\[(?<symbols>[^\]]*)\]|\[(?<list>[^\]]*)\])/

        class << self
          # The actions in the `only:` option of +line+, or nil when it has none.
          def listed(line)
            match = line.match(ONLY)
            (match[:symbols] || match[:list]).to_s.scan(/\w+/) if match
          end

          # +line+ with its `only:` option listing +actions+.
          def relist(line, actions)
            line.sub(ONLY, ", only: #{only_source(actions)}")
          end

          # The message for the actions that are not known, or nil when all are.
          def unknown_message(actions)
            unknown = actions - ALL
            "unknown action: #{unknown.join(", ")} (use #{ALL.join(", ")})" unless unknown.empty?
          end

          # The Ruby source of the `only:` list for the +actions+: `%i[index show]`.
          def only_source(actions)
            "%i[#{ALL.intersection(actions).join(" ")}]"
          end
        end
      end
    end
  end
end
