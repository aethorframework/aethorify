# frozen_string_literal: true

require "prism"

module Aethorify
  module Apply
    # The code of a Ruby file without what does not change what it does: its tokens (Prism), with no
    # comments (`frozen_string_literal` and `=begin` blocks included), line breaks, parentheses or commas
    # before a closing bracket, and every string quoted the same way. Two files with the same code are the
    # same file reformatted, as `rubocop -a` reformats one, or with other comments.
    module RubyCode
      # Tokens that only lay the code out or comment it.
      LAYOUT = %i[COMMENT EMBDOC_BEGIN EMBDOC_LINE EMBDOC_END NEWLINE IGNORED_NEWLINE EOF].freeze
      PARENTHESES = %i[PARENTHESIS_LEFT PARENTHESIS_LEFT_PARENTHESES PARENTHESIS_RIGHT].freeze
      CLOSING = %i[BRACE_RIGHT BRACKET_RIGHT PARENTHESIS_RIGHT].freeze
      # The tokens that open or close a string, as `'` or `"`.
      QUOTES = [:STRING_BEGIN, :STRING_END].product(%w[' "]).freeze
      NAMES = %i[IDENTIFIER CONSTANT METHOD_NAME LABEL].freeze

      module_function

      # @param body [String] a Ruby file
      # @return [Array<Array(Symbol, String)>, nil] its code, nil when it is not Ruby that parses
      def of(body)
        tokens = significant(body)
        return unless tokens

        tokens.reject.with_index do |(type, _), index|
          PARENTHESES.include?(type) || (type == :COMMA && CLOSING.include?(tokens.dig(index + 1, 0)))
        end
      end

      # @param body [String] a Ruby file
      # @return [Array<String>] the names its code uses (methods, variables, constants, keys), comments
      #   left out; none when it does not parse
      def names(body)
        Array(of(body)).filter_map { |type, value| value.delete_suffix(":") if NAMES.include?(type) }.uniq
      end

      # @return [Array<Array(Symbol, String)>, nil] the tokens without comments and line breaks, each
      #   string's quotes as `"`
      def significant(body)
        result = Prism.lex(body.dup.force_encoding(Encoding::UTF_8))
        return if result.failure?

        result.value.filter_map do |token, _state|
          type = token.type
          [type, quoted(type, token.value)] unless LAYOUT.include?(type)
        end
      end

      def quoted(type, value)
        QUOTES.include?([type, value]) ? '"' : value
      end

      private_class_method :significant, :quoted
    end
  end
end
