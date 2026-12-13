# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The controller actions that call the model, as Ruby source.
      class ModelActions
        # @param names [Names]
        def initialize(names)
          @names = names
        end

        def index
          <<~RUBY
            def index
              render_jsonapi #{@names.blueprint_name}, #{@names.class_name}.all
            end
          RUBY
        end

        def show
          <<~RUBY
            def show
              render_jsonapi #{@names.blueprint_name}, #{@names.class_name}.find(params[:id])
            end
          RUBY
        end

        def create
          <<~RUBY
            def create
              attributes = validated_attributes(#{@names.contract_name("create")})
              return unless attributes

              render_jsonapi #{@names.blueprint_name}, #{@names.class_name}.create!(attributes), status: :created
            end
          RUBY
        end

        def update
          record = @names.singular_name
          <<~RUBY
            def update
              attributes = validated_attributes(#{@names.contract_name("update")})
              return unless attributes

              #{record} = #{@names.class_name}.find(params[:id])
              #{record}.update!(attributes)
              render_jsonapi #{@names.blueprint_name}, #{record}
            end
          RUBY
        end

        def destroy
          <<~RUBY
            def destroy
              #{@names.class_name}.find(params[:id]).destroy!
              head :no_content
            end
          RUBY
        end
      end
    end
  end
end
