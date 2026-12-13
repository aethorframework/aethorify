# frozen_string_literal: true

module Aethorify
  module Gemfile
    # Removes gems from a Gemfile: the `gem` line of each, with any version or options on that line, and
    # the `group ... do` block it leaves empty. A gem the Gemfile does not declare changes nothing.
    module Removal
      EMPTY_GROUP = /^\n?[ \t]*group\b[^\n]*\bdo[ \t]*\n(?:[ \t]*\n)*[ \t]*end[ \t]*\n/

      module_function

      # @param body [String] the Gemfile
      # @param names [Array<String>] the gems to remove
      # @return [String]
      def apply(body, names)
        return body if names.empty?

        names.reduce(body) { |text, name| text.gsub(line(name), "") }.gsub(EMPTY_GROUP, "")
      end

      def line(name)
        /^[ \t]*gem[ \t]+["']#{Regexp.escape(name)}["'][^\n]*\n/
      end
      private_class_method :line
    end
  end
end
