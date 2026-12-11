# frozen_string_literal: true

require "active_support/core_ext/module/delegation"

module Aethorify
  # The values an organizer (see Aethorify::Organizer) passes from one step to the next. Immutable: each
  # step returns new values, and the organizer builds a new context with them. Every key has a reader
  # (`context.member`); `context[:member]` and `context.to_h` work too.
  class OperationContext
    # @param values [Hash{Symbol => Object}]
    # @raise [ArgumentError] for a key named like a method of the context (`keys`, `merge`, `class`, ...)
    def initialize(values = {})
      @values = values.to_h.transform_keys(&:to_sym).freeze
      @values.each { |key, value| define_reader(key, value) }
      freeze
    end

    # @return [OperationContext] a new context with the values added
    def merge(values)
      OperationContext.new(@values.merge(values.to_h))
    end

    # @raise [KeyError] when the key is missing
    def [](key)
      @values.fetch(key)
    end

    # `key?(key)` and `keys` (an Array of Symbols), as in a Hash.
    delegate :key?, :keys, to: :@values

    # @return [Hash{Symbol => Object}] the values, frozen
    def to_h
      @values
    end

    private

    def define_reader(key, value)
      if OperationContext.method_defined?(key)
        raise ArgumentError, "#{key} is a method of OperationContext; use another key"
      end

      define_singleton_method(key) { value }
    end
  end
end
