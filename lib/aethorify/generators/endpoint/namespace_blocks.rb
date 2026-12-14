# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The nested `namespace :v1 do ... end` blocks of config/routes.rb a resource goes in, outermost first.
      # They are found by their indentation, as Rails writes them, so a block of the same name that sits
      # somewhere else is never taken for this one.
      class NamespaceBlocks
        NAMESPACE = /^(?<indent>[ \t]*)namespace :%<name>s do\b[^\n]*\n/

        # @param source [String] routes.rb
        # @param names [Array<String>] the blocks, outermost first; none means the whole source
        def initialize(source, names)
          @source = source
          @names = names
        end

        # @return [String, nil] what is inside the innermost block, nil when a block is missing
        def inside
          range = innermost
          @source[range] if range
        end

        # @param old [String] text inside the innermost block
        # @param new [String] what takes its place
        # @return [String, nil] the source with +old+ replaced inside that block only
        def replace(old, new)
          range = innermost
          return unless range

          @source.dup.tap { |text| text[range] = @source[range].sub(old, new) }
        end

        private

        def innermost
          @names.reduce(0...@source.length) do |range, name|
            return nil unless (range = block(range, name))

            range
          end
        end

        # The range of the lines inside `namespace :name do ... end` within +range+.
        def block(range, name)
          opening = @source[range].match(Regexp.new(format(NAMESPACE.source, name: Regexp.escape(name))))
          return unless opening

          from = range.begin + opening.end(0)
          closing = @source[from...range.end].match(/^#{Regexp.escape(opening[:indent])}end\b/)
          from...(from + closing.begin(0)) if closing
        end
      end
    end
  end
end
