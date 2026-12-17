# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Service
      module AethorYml
        # A key of a YAML text with the lines indented under it, to edit that part of the text without
        # parsing and dumping the rest, so the operator's comments and layout stay as they are. It reads
        # blocks by indentation only. A block shares the lines of the whole text, so an edit of one shows
        # in all.
        class YamlBlock
          DEFAULT_UNIT = "  "
          # What a key may hold on its own line and still be an empty block: `{}`, `null`, `~`.
          EMPTY_ONLY = /\A(?:\{\s*\}|null|Null|NULL|~)\z/
          EMPTY_VALUE = /(?<=:)[ \t]*(?:\{\s*\}|null|Null|NULL|~)(?=[ \t]*(?:#.*)?\n?\z)/

          # Reading a line: how far it is indented and whether it says anything.
          module Line
            module_function

            # @return [Integer]
            def indent(line)
              line[/\A */].size
            end

            # @return [Boolean]
            def blank?(line)
              line.strip.empty?
            end

            # @return [Boolean] whether the line is a comment
            def comment?(line)
              line.lstrip.start_with?("#")
            end
          end

          class << self
            # @param text [String]
            # @return [YamlBlock] the whole text, as a block whose entries are the top-level keys
            def document(text)
              lines = text.lines
              new(lines, -1, lines.size - 1)
            end
          end

          # @param lines [Array<String>] the lines of the whole text, shared by every block
          # @param first [Integer] the line of the key (-1 for the whole text)
          # @param last [Integer] the last line under it
          def initialize(lines, first, last)
            @lines = lines
            @first = first
            @last = last
          end

          # @param key [String]
          # @param indent [Integer] the key's indentation
          # @return [YamlBlock, nil] the block of the key under this one, or nil when there is none. A key with a
          #   value on its own line (`key: {}`) does not count.
          def find(key, indent)
            locate(/\A {#{indent}}#{key}:\s*(#.*)?\n?\z/, indent)
          end

          # @param key [String]
          # @param indent [Integer] the key's indentation
          # @return [YamlBlock, nil] like {#find}, but the key may hold a value on its own line
          def find_any(key, indent)
            locate(/\A {#{indent}}#{key}:(?:[ \t].*)?\n?\z/, indent)
          end

          # @return [String] the indentation step used under the key; two spaces when it has nothing yet
          def unit
            child = body.find { |line| !Line.blank?(line) && !Line.comment?(line) }
            child ? child[/\A */] : DEFAULT_UNIT
          end

          # @return [String] the line of the key itself, without an empty value (`{}`, `null`, `~`) it holds
          def header
            @lines[@first].sub(EMPTY_VALUE, "")
          end

          # @return [Boolean] whether the key holds a value on its own line that is not empty (`key: {a: 1}`):
          #   it cannot be edited as text without losing it
          def opaque?
            value = @lines[@first].sub(/\A *[^:]+:/, "").sub(/(?:\A|[ \t])#.*\z/m, "").strip
            !value.empty? && !value.match?(EMPTY_ONLY)
          end

          # Sets the entries of a child key: an existing child keeps the entries that are not +owned+ and
          # gets the new ones first; a missing child is added after the last line of this block. A child
          # whose value on its own line has content (`api: {openapi: /x}`) is left as it is.
          #
          # @param key [String] the child
          # @param owned [Regexp] the entries of the child the new ones replace, matched against their first line
          # @yieldparam indent [String] the indentation of the entries
          # @yieldparam unit [String] the indentation step of the file
          # @yieldreturn [Array<String>] the new entries
          # @return [void]
          def put(key, owned)
            step = unit
            width = step.size
            entries = yield(step * 2, step)
            child = find_any(key, width) || add(key, step)
            child.rewrite(entries, width * 2, owned)
          end

          # Replaces the key and its lines with the key, the new +entries+ and the entries under it that are not
          # +owned+. A sequence item (`- x`) at the indent of the entries belongs to the key above it: YAML allows
          # `versions:` and its items at the same indent. Does nothing for a key whose value on its own line has
          # content.
          #
          # @param entries [Array<String>] the new entries
          # @param indent [Integer] the indentation of the entries under the key
          # @param owned [Regexp] the entries to replace, matched against their first line
          # @return [void]
          def rewrite(entries, indent, owned)
            return if opaque?

            kept = body.slice_before(/\A {#{indent}}(?!-(?:\s|\z))\S/).reject { |entry| entry.first.match?(owned) }
            @lines[@first..@last] = [header, *entries, *kept.flatten]
          end

          # @return [String] the whole text
          def to_s
            @lines.join
          end

          private

          def locate(pattern, indent)
            first = ((@first + 1)..@last).find { |index| @lines[index].match?(pattern) }
            self.class.new(@lines, first, last_under(first, indent)) if first
          end

          # @return [YamlBlock] the new, empty child, after the last line of this block. A last line that ends
          #   the file without a newline gets one, so the new key starts on its own line.
          def add(key, step)
            first = @last + 1
            tail = @lines[@last]
            @lines[@last] = tail.sub(/\n?\z/, "\n")
            @lines.insert(first, "#{step}#{key}:\n")
            self.class.new(@lines, first, first)
          end

          def body
            @lines[(@first + 1)..@last]
          end

          # The block ends before the next line that is not more indented, and does not keep trailing blanks.
          def last_under(first, indent)
            size = @lines.size
            stop = ((first + 1)...size).find { |index| outside?(index, indent) } || size
            (first...stop).reverse_each.find { |index| index == first || !Line.blank?(@lines[index]) }
          end

          def outside?(index, indent)
            line = @lines[index]
            !Line.blank?(line) && Line.indent(line) <= indent
          end
        end
      end
    end
  end
end
