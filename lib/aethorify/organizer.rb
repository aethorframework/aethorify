# frozen_string_literal: true

require_relative "operation_context"

module Aethorify
  # An alternative to one large operation: a flow of small operations (steps), run in order inside one
  # transaction. Included in an app's `ApplicationOrganizer`, which inherits from its
  # `ApplicationOperation`, so organizers share what the app adds to its operations:
  #
  #   class ApplicationOrganizer < ApplicationOperation
  #     include Aethorify::Organizer
  #   end
  #
  #   class Members::Enroll < ApplicationOrganizer
  #     expects :input
  #     promises :member
  #
  #     steps Members::ValidateEnrollment, Members::Persist, Members::ReserveSeat
  #   end
  #
  #   result = Members::Enroll.new.call(input: params.to_unsafe_h)
  #   render_result result.fmap(&:member), MemberBlueprint
  #
  # Each step is an operation that declares `expects` and `promises`, receives the OperationContext and
  # returns a Hash with the keys it promised. The first Failure stops the flow and rolls back every write
  # of the flow, nested organizers included. `call` returns `Success(OperationContext)` or that Failure.
  #
  # The keys are checked before anything runs (`check_keys`): a step that expects a key that neither the
  # organizer's `expects` nor an earlier step's `promises` provides raises ContractError. At run time, a
  # step that does not return a promised key raises ContractError too. Both are programming errors, not
  # Failures.
  module Organizer
    # A step or organizer breaks its `expects` / `promises` declarations.
    class ContractError < StandardError
      class << self
        # @raise [ContractError] when `keys` has a key that is not in `available`
        def raise_if_missing(what, keys, available)
          missing = keys - available
          raise new("#{what} #{missing.join(", ")}, missing") unless missing.empty?
        end

        # @param operation [Class] a step
        # @param available [Array<Symbol>] the keys the steps before it provide
        # @return [Array<Symbol>] the keys the step adds
        # @raise [ContractError] when the step expects a key that is not available
        def promised_after(operation, available)
          raise_if_missing("#{operation} expects", operation.expected_keys, available)
          operation.promised_keys
        end
      end
    end

    # The class methods of an organizer.
    module ClassMethods
      # @param operations [Array<Class>] operations, organizers included
      def steps(*operations)
        list = operations.freeze
        define_singleton_method(:step_classes) { list }
      end

      # @return [Array<Class>]
      def step_classes = []

      # Checks that every step's `expects` is provided by the organizer or an earlier step, and that the
      # steps provide the organizer's `promises`. Call it in a spec to catch a broken flow early.
      #
      # @raise [ContractError]
      def check_keys
        provided = step_classes.reduce(expected_keys) do |available, operation|
          available | ContractError.promised_after(operation, available)
        end
        ContractError.raise_if_missing("#{name} promises", promised_keys, provided)
      end

      # @return [OperationContext] the input as a context, after checking the flow and the input keys
      def context_for(input)
        check_keys
        OperationContext.new(input).tap do |context|
          ContractError.raise_if_missing("#{name} expects", expected_keys, context.keys)
        end
      end
    end

    class << self
      # Defines `call` on the class itself: Dry::Operation wraps the `call` a class defines (so `step`
      # stops at a Failure), not one that comes from a module.
      #
      # @param base [Class] an operation class
      def included(base)
        super
        base.extend(ClassMethods)
        base.define_method(:call) { |input = {}| organize(input) }
      end
    end

    # Runs the steps: what `call` does.
    #
    # @param input [Hash, OperationContext] the values the organizer `expects`
    # @return [Dry::Monads::Result] Success(OperationContext) or the first Failure
    def organize(input)
      organizer = self.class
      context = organizer.context_for(input)
      transaction { organizer.step_classes.reduce(context) { |current, operation| run(operation, current) } }
    end

    private

    def run(operation, context)
      values = step(operation.new.call(context)).to_h
      ContractError.raise_if_missing("#{operation} promises", operation.promised_keys, values.keys)
      context.merge(values)
    end
  end
end
