# frozen_string_literal: true

module Aethorify
  module CLI
    module Commands
      class Generate
        # The name of a page inside the module of its API version: `health` becomes `v1/health`, so Rails'
        # controller generator writes `V1::HealthController` and routes it in `namespace :v1`. A name that
        # starts with a version is left as it is.
        class VersionedName
          PATTERN = %r{\Av\d+/}

          # @param name [String, nil] the name given to `aethorify g page`
          # @param version [String] the version to put in front of it
          def initialize(name, version)
            @name = name.to_s
            @version = version
          end

          # @param arguments [Array<String>] the arguments of the generator
          # @return [Array<String>] the same arguments with the name prefixed with the version
          def in(arguments)
            return arguments if @name.empty? || @name.match?(PATTERN)

            arguments.map { |argument| argument == @name ? "#{@version}/#{@name}" : argument }
          end
        end
      end
    end
  end
end
