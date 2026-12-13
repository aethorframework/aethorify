# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Api
      module JsonApi
        # Adds `generators` to the directories `config.autoload_lib` ignores. The generators in
        # `lib/generators` are not application code: Zeitwerk cannot load them and eager loading
        # (production) would fail.
        class AutoloadLibPatch
          IGNORE = /(?<head>autoload_lib\(\s*ignore:\s*%w\[)(?<words>[^\]]*)(?<tail>\])/
          DIRECTORY = "generators"

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              body.sub(IGNORE) do
                match = Regexp.last_match
                words = match[:words].split
                next match[0] if words.include?(DIRECTORY)

                "#{match[:head]}#{[*words, DIRECTORY].join(" ")}#{match[:tail]}"
              end
            end
          end
        end
      end
    end
  end
end
