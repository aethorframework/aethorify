# frozen_string_literal: true

require "active_support/core_ext/module/delegation"

module Aethorify
  module Generators
    module Endpoint
      # One attribute of the resource, seen as the Ruby source `aethor:endpoint` writes for it: a JSON schema
      # property, a contract rule and, for a reference, the id of its parent.
      class Field
        CONTRACT_TYPES = {
          text: :string,
          integer: :integer,
          bigint: :integer,
          float: :float,
          decimal: :decimal,
          boolean: :bool,
          date: :date,
          datetime: :date_time,
          timestamp: :date_time,
          time: :time,
          references: :integer,
          belongs_to: :integer,
        }.freeze
        SCHEMA_TYPES = {
          integer: { type: :integer },
          bigint: { type: :integer },
          float: { type: :number },
          decimal: { type: :string },
          boolean: { type: :boolean },
          date: { type: :string, format: :date },
          datetime: { type: :string, format: :"date-time" },
          timestamp: { type: :string, format: :"date-time" },
          time: { type: :string, format: :time },
          uuid: { type: :string, format: :uuid },
          references: { type: :integer },
          belongs_to: { type: :integer },
        }.freeze

        # @param attribute [#column_name, #name, #type, #reference?] a Rails generated attribute
        def initialize(attribute)
          @attribute = attribute
        end

        delegate :reference?, :name, to: :@attribute

        # `name: { type: :string }`
        def property_line
          schema = SCHEMA_TYPES.fetch(type, { type: :string })
          "#{column}: { #{schema.map { |key, value| "#{key}: #{value.inspect}" }.join(", ")} }"
        end

        # `required(:name).filled(:string)`; +presence+ is `required` or `optional`.
        def contract_line(presence)
          "#{presence}(:#{column}).filled(:#{CONTRACT_TYPES.fetch(type, :string)})"
        end

        def column
          @attribute.column_name
        end

        # The id of the parent of a reference, which `attributes_for` leaves out.
        def parent_merge
          ".merge(#{column}: create(:#{name}).id)"
        end

        # factory_bot writes `group { nil }` for a reference, which the model rejects (`Group must exist`).
        def nil_pattern
          /^(\s*)#{name} \{ nil \}$/
        end

        # What replaces the line of #nil_pattern: the association of the factory.
        def association
          "\\1#{name}"
        end

        private

        def type
          @attribute.type.to_sym
        end
      end
    end
  end
end
