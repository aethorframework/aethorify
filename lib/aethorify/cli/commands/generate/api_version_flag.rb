# frozen_string_literal: true

module Aethorify
  module CLI
    module Commands
      class Generate
        # `--api-version VERSION` (or `--api-version=VERSION`) among the arguments of `aethorify g`: the version
        # of the API an endpoint belongs to. Only the Aethor generators know it, so it is taken out of what goes
        # to Rails.
        class ApiVersionFlag
          FLAG = "--api-version"

          # @param args [Array<String>] the arguments as given
          def initialize(args)
            @args = args
            @index = args.index { |arg| arg.start_with?(FLAG) }
          end

          # @return [String, nil] the version, nil when the flag is absent
          def version
            return unless @index

            inline.empty? ? @args[@index + 1] : inline
          end

          # @return [Array<String>] the arguments without the flag and its value
          def rest
            return @args unless @index

            @args.take(@index) + @args.drop(@index + width)
          end

          private

          # What follows `--api-version=`, empty for `--api-version v2`.
          def inline
            @args[@index].delete_prefix(FLAG).delete_prefix("=")
          end

          # `--api-version v2` takes two arguments, `--api-version=v2` one.
          def width
            inline.empty? ? 2 : 1
          end
        end
      end
    end
  end
end
