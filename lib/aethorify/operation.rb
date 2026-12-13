# frozen_string_literal: true

require "dry/operation"
require "dry/operation/extensions/active_record"

module Aethorify
  # Base of every operation: one business action, written as steps that stop at the first Failure.
  # An app's `ApplicationOperation` inherits from it, as `ApplicationRecord` does from `ActiveRecord::Base`.
  #
  #   class CreateOrder < ApplicationOperation
  #     def call(input)
  #       transaction do
  #         attributes = step(validate(CreateOrderContract, input))
  #         Order.create!(attributes)
  #       end
  #     end
  #   end
  #
  # `call` returns `Success(value)` or the first `Failure`. Failures that controllers render:
  #   Failure(:not_found)
  #   Failure([:invalid, errors])
  #
  # Call another operation with `step(Other.new.call(...))`. Without `step`, its Failure is lost, and when
  # it runs inside a `transaction` its writes are not rolled back.
  #
  # As a step of an organizer (see Aethorify::Organizer), an operation declares the context keys it reads
  # and the ones it adds, and `call(context)` returns a Hash with the promised keys:
  #
  #   class Members::Persist < ApplicationOperation
  #     expects :attributes
  #     promises :member
  #
  #     def call(context)
  #       { member: Member.create!(context.attributes) }
  #     end
  #   end
  class Operation < Dry::Operation
    include Dry::Operation::Extensions::ActiveRecord

    class << self
      # The context keys this operation reads when it runs as a step of an organizer.
      def expects(*keys)
        expected = (expected_keys | keys).freeze
        define_singleton_method(:expected_keys) { expected }
      end

      # The context keys this operation adds when it runs as a step of an organizer.
      def promises(*keys)
        promised = (promised_keys | keys).freeze
        define_singleton_method(:promised_keys) { promised }
      end

      # @return [Array<Symbol>]
      def expected_keys = []

      # @return [Array<Symbol>]
      def promised_keys = []
    end

    # Protected, not private: operations call these helpers on themselves.
    protected

    # @param contract [Class] a Dry::Validation contract
    # @return [Dry::Monads::Result] Success(attributes) or Failure([:invalid, errors])
    def validate(contract, input)
      contract.new.call(input).to_monad.either(
        ->(valid) { Success(valid.to_h) },
        ->(invalid) { Failure([:invalid, invalid.errors]) },
      )
    end

    # @param model [Class] an Active Record model
    # @return [Dry::Monads::Result] Success(every record of the model, as a relation)
    def all_records(model)
      Success(model.all)
    end

    # @return [Dry::Monads::Result] Success(record) or Failure(:not_found)
    def find_record(model, id)
      record = model.find_by(id: id)
      record ? Success(record) : Failure(:not_found)
    end
  end
end
