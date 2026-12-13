# frozen_string_literal: true

require_relative "../../capabilities/quality/rspec_rubocop/module_comment_patch"

module Aethorify
  module Generators
    module Endpoint
      # The comments the model and the controller of a resource get when they have none: Rails' generators
      # write both without one, which Reek reports (IrresponsibleModule). The files `aethor:endpoint` writes
      # from its own templates come with theirs.
      class ClassComments
        class << self
          # @param names [Names]
          # @return [String] the comment of the model
          def model_comment(names)
            "#{names.class_name}: the model the #{names.controller_class} endpoints read and write."
          end

          # @param names [Names]
          # @return [String] the comment of the controller, which Controller#source also writes
          def controller_comment(names)
            "The JSON:API endpoints of #{names.class_name}."
          end
        end

        # @param names [Names]
        # @param layout [Layout]
        # @param app [App]
        def initialize(names, layout, app)
          @names = names
          @layout = layout
          @app = app
        end

        # @return [Array<Array(String, String)>] each file that lacks its comment, with its body commented
        def changes
          described.filter_map do |path, (name, comment)|
            body = @app.read(path)
            next unless body

            patched = Capabilities::Quality::RspecRubocop::ModuleCommentPatch.new(name, comment).apply(body)
            [path, patched] unless patched == body
          end
        end

        private

        def described
          names = @names
          layout = @layout
          comments = self.class
          {
            layout.model => [names.class_name, comments.model_comment(names)],
            layout.controller => [names.controller_class, comments.controller_comment(names)],
          }
        end
      end
    end
  end
end
