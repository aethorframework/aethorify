# frozen_string_literal: true

require_relative "api_version_flag"

module Aethorify
  module CLI
    module Commands
      class Generate
        # The arguments that follow a generator command: `NAME [field:type ...] [--option ...]`.
        class Arguments
          ATTRIBUTE = /\A\w+:/
          OPERATIONS_FLAGS = %w[-o --operations].freeze

          # @param args [Array<String>] the arguments as given; `--api-version v2` (or `--api-version=v2`) is
          #   taken out, since only the Aethor generators know it
          def initialize(args)
            flag = CLI::Commands::Generate::ApiVersionFlag.new(args)
            @api_version = flag.version
            @args = flag.rest
          end

          # @return [String, nil] the version asked for with `--api-version`, nil when the generator's default applies
          attr_reader :api_version

          # @return [Array<String>] `--api-version VERSION` when asked for, for the Aethor generators
          def api_version_option
            api_version ? [CLI::Commands::Generate::ApiVersionFlag::FLAG, api_version] : []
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
