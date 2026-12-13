# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The controller actions that call one operation each, as Ruby source.
      class OperationActions
        # @param names [Names]
        def initialize(names)
          @names = names
        end

        def index
          render_result("index", "#{@names.operation_name("index")}.new.call")
        end

        def show
          render_result("show", "#{@names.operation_name("show")}.new.call(params.expect(:id))")
        end

        def create
          render_result(
            "create",
            "#{@names.operation_name("create")}.new.call(params.to_unsafe_h)",
            ", status: :created"
          )
        end

        def update
          call = "#{@names.operation_name("update")}.new.call(params.expect(:id), params.to_unsafe_h)"
          render_result("update", call)
        end

        def destroy
          <<~RUBY
            def destroy
              result = #{@names.operation_name("destroy")}.new.call(params.expect(:id))
              return render_failure(result.failure) if result.failure?

              head :no_content
            end
          RUBY
        end

        private

        def render_result(action, call, options = "")
          <<~RUBY
            def #{action}
              render_result #{call}, #{@names.blueprint_name}#{options}
            end
          RUBY
        end
      end
    end
  end
end
