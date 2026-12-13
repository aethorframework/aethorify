# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The source of a request spec, which gets schemas and operations added without changing what is there.
      # It never changes in place: each addition answers a new text.
      class RequestSpecText
        PATH = /^(?<indent>[ \t]*)path "%<path>s" do[ \t]*$/

        def initialize(text)
          @text = text
        end

        def to_s
          @text
        end

        # Whether the spec declares the local variable +name+.
        def declares?(name)
          @text.match?(/^\s*#{name} = /)
        end

        # Adds +source+ before the first `path` block, or else before the closing `end` of the spec.
        def add_schemas(source)
          insert(@text.index(/^[ \t]*path "/) || closing_end, source)
        end

        # Documents operations on +path+: adds to its block the ones whose verb it does not have yet, or adds
        # the whole +block+ when the spec has no such path.
        # @param operations [Hash{String => String}] the source of each operation, by verb
        def add_operations(path, operations, block)
          return add_to_path(path, operations) if path_start(path).is_a?(MatchData)

          insert(closing_end, "\n#{block}")
        end

        private

        def add_to_path(path, operations)
          body = path_body(path)
          return self unless body

          insert(body.end, missing(body, operations).map { |source| "\n#{source}" }.join)
        end

        # The source of the operations whose verb is not in the +body+ of a path.
        def missing(body, operations)
          operations.reject { |verb, _source| @text[body].match?(/^\s*#{verb}\(/) }.values
        end

        def path_start(path)
          @text.match(Regexp.new(format(PATH.source, path: Regexp.escape(path))))
        end

        # The range between the `path` line and its closing `end`, or nil when it has none.
        def path_body(path)
          start = path_start(path)
          from = start.end(0)
          close = @text.index(/^#{start[:indent]}end[ \t]*$/, from)
          (from...close) if close
        end

        def closing_end
          @text.rindex(/^end[ \t]*$/) || raise(ArgumentError, "the spec has no closing `end`")
        end

        def insert(position, source)
          self.class.new(@text.dup.insert(position, source))
        end
      end
    end
  end
end
