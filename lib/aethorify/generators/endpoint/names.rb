# frozen_string_literal: true

require "active_support/core_ext/string/inflections"

module Aethorify
  module Generators
    module Endpoint
      # The names a resource goes by in the files `aethor:endpoint` writes: its class, the classes around it
      # (blueprint, controller, contracts, operations) and its JSON:API type. The controller sits in the
      # module of the API version (`V1::OrdersController`); everything else is shared by every version.
      Names = Data.define(:class_name, :singular_name, :plural_name, :api_version) do
        def blueprint_name
          "#{class_name}Blueprint"
        end

        # `V1::OrdersController`, `V1::Admin::OrdersController` for `Admin::Order`.
        def controller_class
          "#{api_version.camelize}::#{class_name.pluralize}Controller"
        end

        def contract_name(action)
          "#{action.camelize}#{class_name}Contract"
        end

        def operation_name(action)
          "#{class_name.pluralize}::#{action.camelize}"
        end

        def resource_type
          plural_name.dasherize
        end

        def factory_name
          singular_name.to_sym.inspect
        end

        # Prefix of the named schemas: `Order`, `AdminOrder` for `Admin::Order`.
        def schema_prefix
          class_name.delete(":")
        end

        # What the request spec writer needs to know about the names.
        def request_names
          {
            class_name: class_name,
            tag: class_name.pluralize,
            singular: singular_name.tr("_", " "),
            plural: plural_name.tr("_", " "),
            type: resource_type,
          }
        end
      end
    end
  end
end
