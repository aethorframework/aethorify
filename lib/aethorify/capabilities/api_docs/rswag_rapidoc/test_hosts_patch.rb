# frozen_string_literal: true

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagRapidoc
        # Adds www.example.com to config.hosts in config/environments/test.rb.
        class TestHostsPatch
          MARKER = "www.example.com"
          SNIPPET = <<~RUBY

            # Rails request specs use www.example.com as the default host.
            config.hosts << "www.example.com"
          RUBY

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              return body if body.include?(MARKER)
              return body unless body.match?(/^end\s*$/)

              body.sub(/\n*end\s*\z/, "\n#{SNIPPET}end\n")
            end
          end
        end
      end
    end
  end
end
