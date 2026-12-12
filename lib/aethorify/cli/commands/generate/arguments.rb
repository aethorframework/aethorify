# frozen_string_literal: true

module Aethorify
  module CLI
    module Commands
      class Generate
        # The arguments that follow a generator command: `NAME [field:type ...] [--option ...]`.
        class Arguments
          ATTRIBUTE = /\A\w+:/
          SPEC_FLAGS = %w[--request-specs --no-request-specs --skip-request-specs].freeze
          OPERATIONS_FLAGS = %w[-o --operations].freeze

          # @param args [Array<String>]
          def initialize(args)
            @args = args
          end

          # @return [Array<String>] the arguments as given
          def all
            @args
          end

          # @return [Boolean]
          def help?
            @args.intersect?(%w[-h --help])
          end

          # @return [String, nil] the first argument that is not an option
          def name
            positional.first
          end

          # @return [Array<String>] the `field:type` arguments
          def attributes
            @args.grep(ATTRIBUTE)
          end

          # @return [Array<String>] the arguments that are neither options nor attributes, after the name
          def words
            positional.drop(1).grep_v(ATTRIBUTE)
          end

          # @return [Boolean] whether the controller should call operations (`-o`, `--operations`)
          def operations?
            @args.intersect?(OPERATIONS_FLAGS)
          end

          # @return [Array<String>] `--operations` when asked for, for the Aethor generators
          def operations_option
            operations? ? ["--operations"] : []
          end

          # @return [Array<String>] the arguments without `-o` and `--operations`, which Rails does not know
          def without_operations
            @args - OPERATIONS_FLAGS
          end

          # @return [Array<String>] `--actions a b`, or nothing when the option is absent
          def actions_option
            index = @args.index("--actions")
            return [] unless index

            ["--actions", *values_after(index)]
          end

          # @return [Array<String>] the arguments without `--actions a b`
          def without_actions
            index = @args.index("--actions")
            dropped = index ? (index..(index + values_after(index).size)).to_a : []
            @args.reject.with_index { |arg, position| dropped.include?(position) || OPERATIONS_FLAGS.include?(arg) }
          end

          # @return [Array<String>] the flag that stops Rails from writing a request spec, unless one was given
          def spec_flags
            @args.intersect?(SPEC_FLAGS) ? [] : ["--no-request-specs"]
          end

          private

          def positional
            @args.reject { |arg| arg.start_with?("-") }
          end

          def values_after(index)
            @args.drop(index + 1).take_while { |arg| !arg.start_with?("-") }
          end
        end
      end
    end
  end
end
