# frozen_string_literal: true

require "active_support/core_ext/module/delegation"

require_relative "field"
require_relative "model"

module Aethorify
  module Generators
    module Endpoint
      # The attributes of the resource: the ones given, or else the columns of its model.
      class Fields
        # The presence of each rule: a field is required to create, and optional to update.
        PRESENCE = { "create" => "required" }.freeze

        class << self
          # @param attributes [Array] the attributes given on the command line
          # @param class_name [String] the model to read the columns of when there are none
          def build(attributes, class_name)
            new(attributes.empty? ? Model.new(class_name).attributes : attributes)
          end
        end

        def initialize(attributes)
          @fields = attributes.map { |attribute| Field.new(attribute) }
        end

        delegate :empty?, to: :@fields

        def columns
          @fields.map(&:column)
        end

        # The fields that reference a parent record (`group:references`).
        def parents
          @fields.select(&:reference?)
        end

        # One `name: { type: :string }` line per attribute.
        def property_lines
          @fields.map(&:property_line)
        end

        # One `required(:name).filled(:string)` line per attribute (`optional` when updating).
        def contract_lines(action)
          @fields.map { |field| field.contract_line(PRESENCE.fetch(action, "optional")) }
        end

        # Ruby source of the attributes that create a valid record: the factory's, plus the id of
        # the parent of each reference.
        def valid_attributes(factory)
          "attributes_for(#{factory})#{parents.map(&:parent_merge).join}"
        end
      end
    end
  end
end
