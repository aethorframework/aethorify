# frozen_string_literal: true

require_relative "actions"
require_relative "class_comments"
require_relative "model_actions"
require_relative "operation_actions"

module Aethorify
  module Generators
    module Endpoint
      # The Ruby source of the controller of a resource: the actions asked for, calling the model or,
      # with operations, one operation per action.
      class Controller
        # @param names [Names] the names of the resource
        # @param actions [Array<String>] the actions to write
        # @param style [#index, #show, #create, #update, #destroy] the source of each action
        def initialize(names, actions, style)
          @names = names
          @actions = Actions::ALL & actions
          @style = style
        end

        # The whole controller.
        def source
          <<~RUBY
            # frozen_string_literal: true

            # #{ClassComments.controller_comment(@names)}
            class #{@names.controller_class} < ApplicationController
            #{actions_source(@actions).chomp}
            end
          RUBY
        end

        # The actions that a controller with +current+ as its source lacks, ready to go before its last `end`;
        # nil when it has them all.
        def addition(current)
          missing = @actions.reject { |action| current.match?(/^\s*def #{action}\b/) }
          return if missing.empty?

          "#{"\n" if current.match?(/^\s*def \w/)}#{actions_source(missing)}"
        end

        private

        def actions_source(actions)
          actions.map { |action| @style.public_send(action).gsub(/^(?=.)/, "  ") }.join("\n")
        end
      end
    end
  end
end
