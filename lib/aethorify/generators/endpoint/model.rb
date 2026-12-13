# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The columns of an existing model, as the attributes `aethor:endpoint` takes when none are given.
      class Model
        SKIPPED = %w[id created_at updated_at].freeze

        def initialize(class_name)
          @model = class_name.safe_constantize
        end

        # A foreign key of a `belongs_to` is a reference.
        def attributes
          return [] unless @model.is_a?(Class) && @model < ActiveRecord::Base

          @model.columns_hash.except(*SKIPPED).map { |name, column| parse(name, column.type) }
        rescue StandardError
          []
        end

        private

        def parse(name, type)
          parent = parents[name]
          Rails::Generators::GeneratedAttribute.parse(parent ? "#{parent}:references" : "#{name}:#{type}")
        end

        def parents
          @parents ||= @model.reflect_on_all_associations(:belongs_to).to_h do |parent|
            [parent.foreign_key.to_s, parent.name]
          end
        end
      end
    end
  end
end
