# frozen_string_literal: true

require_relative "actions"
require_relative "model_actions"
require_relative "operation_actions"

module Aethorify
  module Generators
    module Endpoint
      # The Ruby source of the controller of a resource: the actions asked for, calling the model or,
      # with operations, one operation per action.
      class Controller
        # @param class_name [String] the name of the controller class
        # @param actions [Array<String>] the actions to write
        # @param style [#index, #show, #create, #update, #destroy] the source of each action
        def initialize(class_name, actions, style)
          @class_name = class_name
          @actions = Actions::ALL & actions
          @style = style
        end

        # The whole controller.
        def source
          <<~RUBY
            # frozen_string_literal: true

            class #{@class_name} < ApplicationController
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
