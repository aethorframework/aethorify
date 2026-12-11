# frozen_string_literal: true

module Aethorify
  module Standardize
    # Inserts Gemfile gem lines alphabetically into the default section or a named group.
    class GemfileInsert
      # Line classifiers for Gemfile scanning (no document state).
      module Line
        GEM_NAME = /^\s*gem\s+["']([^"']+)["']/
        GROUP_END = /^\s*end\s*$/

        module_function

        def gem_name(text)
          text.match(GEM_NAME)&.captures&.first
        end

        def group_open?(text, symbols = nil)
          match = text.match(/^\s*group\s+(.+?)\s+do\s*$/)
          return false unless match
          return true unless symbols

          declared = match[1].scan(/:(\w+)/).flatten.map(&:to_sym)
          declared.sort == symbols.map(&:to_sym).sort
        end

        # `group ... do`, `source "..." do`, `platforms :jruby do`, `git "..." do |repo|`, ...
        def opens_block?(text)
          text.sub(/#.*$/, "").match?(/\bdo\s*(?:\|[^|]*\|)?\s*$/)
        end

        # A gem line, or the opening line of a nested block.
        def entry?(text)
          gem_name(text) || opens_block?(text)
        end

        def group_end?(text)
          text.match?(GROUP_END)
        end

        def depth_delta(text)
          return 1 if opens_block?(text)
          return -1 if group_end?(text)

          0
        end
      end

      class << self
        # @param body [String]
        # @param entries [Array<Array(String, String)>] name + Gemfile line
        # @return [String]
        def into_default(body, entries)
          Document.new(body).insert_default(entries)
        end

        # @param body [String]
        # @param group [Symbol, Array<Symbol>]
        # @param entries [Array<Array(String, String)>] name + Gemfile line
        # @return [String]
        def into_group(body, group, entries)
          Document.new(body).insert_group(group, entries)
        end
      end

      # One direct entry of a Gemfile section: a gem line, or a nested block (`source "..." do`,
      # `platforms ... do`) sorted by the first gem inside it.
      Entry = Data.define(:index, :name) do
        # @param other [String] a gem name
        # @return [Boolean] whether this entry sorts after it
        def after?(other)
          name.to_s > other
        end
      end

      # The direct entries of a section, so a new gem goes in front of a nested block and never
      # inside one that belongs to another source or platform.
      class Entries
        include Enumerable

        # @param lines [Array<String>]
        # @param from [Integer]
        # @param to [Integer] exclusive
        def initialize(lines, from, to)
          @lines = lines
          @range = from...to
        end

        # @yieldparam entry [Entry]
        def each(&)
          depth = 0
          @range.each do |index|
            line = @lines[index]
            yield Entry.new(index:, name: name_at(index)) if depth.zero? && Line.entry?(line)
            depth += Line.depth_delta(line)
          end
        end

        private

        def name_at(index)
          Line.gem_name(@lines[index]) ||
            @lines[(index + 1)...@range.end].filter_map { |line| Line.gem_name(line) }.first
        end
      end

      # Mutable Gemfile text buffer for alphabetical gem insertion.
      class Document
        def initialize(body)
          @lines = body.lines
        end

        # @param entries [Array<Array(String, String)>]
        # @return [String]
        def insert_default(entries)
          return text if entries.empty?

          insert_sorted(entries, default_range, "")
        end

        # @param group [Symbol, Array<Symbol>]
        # @param entries [Array<Array(String, String)>]
        # @return [String]
        def insert_group(group, entries)
          return text if entries.empty?

          symbols = Array(group)
          range = group_range(symbols)
          return append_group(symbols, entries) unless range

          insert_sorted(entries, range, "  ")
        end

        private

        def text
          @lines.join
        end

        def default_range
          count = @lines.size
          start = @lines.index { |line| Line.gem_name(line) } || count
          start...next_group_index(start, count)
        end

        def next_group_index(start, count)
          offset = @lines[start..]&.index { |line| Line.group_open?(line) }
          offset ? start + offset : count
        end

        def group_range(symbols)
          start = @lines.index { |line| Line.group_open?(line, symbols) }
          return unless start

          finish = matching_end(start)
          (finish && (start + 1))...finish
        end

        def matching_end(start)
          ((start + 1)...@lines.size).find { |index| group_closes_at?(start, index) }
        end

        def group_closes_at?(start, index)
          Line.group_end?(@lines[index]) && depth_between(start, index).zero?
        end

        def depth_between(start, index)
          @lines[start..index].sum { |line| Line.depth_delta(line) }
        end

        def insert_sorted(entries, range, indent)
          pending = missing(entries, range)
          return text if pending.empty?

          place_all(pending, range, indent)
          text
        end

        def place_all(pending, range, indent)
          pending.sort_by(&:first).reverse_each do |name, gem_line|
            @lines.insert(insert_at(name, range.begin, range.end), "#{indent}#{gem_line}\n")
          end
        end

        def missing(entries, range)
          existing = (@lines[range] || []).filter_map { |line| Line.gem_name(line) }
          entries.reject { |name, _line| existing.include?(name) }
        end

        # The line before which +name+ goes, among the direct entries of the section.
        def insert_at(name, from, to)
          Entries.new(@lines, from, to).find { |entry| entry.after?(name) }&.index || to
        end

        def append_group(symbols, entries)
          inner = entries.sort_by(&:first).map { |_name, line| "  #{line}\n" }.join
          label = symbols.map { |symbol| ":#{symbol}" }.join(", ")
          "#{text.sub(/\n*\z/, "\n")}\ngroup #{label} do\n#{inner}end\n"
        end
      end
    end
  end
end
