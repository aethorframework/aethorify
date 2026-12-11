# frozen_string_literal: true

require "blueprinter"

module Aethorify
  # Base of every blueprint. Renders each record as a JSON:API resource object (`id`, `type` and
  # `attributes`); `render(record, root: :data)` wraps it in a document. An app's `ApplicationBlueprint`
  # inherits from it.
  class Blueprint < Blueprinter::Base
    # Turns the fields Blueprinter rendered into a JSON:API resource object: `id`, `type`, and the
    # other fields as `attributes`. Blueprinter ignores what a transformer returns, so it rewrites the
    # hash it receives.
    class JsonApiTransformer < Blueprinter::Transformer
      def transform(result, object, _options)
        result.replace(resource_object(object.class, **result))
      end

      private

      # @return [Hash] the resource object: `id`, `type`, and the other fields as `attributes`
      def resource_object(model, id:, **attributes)
        { id: id.to_s, type: type_of(model), attributes: attributes }
      end

      # @return [String] the JSON:API type of a model, e.g. `order-items`
      def type_of(model)
        types[model] ||= model.model_name.plural.dasherize
      end

      def types
        @types ||= {}
      end
    end

    transform JsonApiTransformer
  end
end
