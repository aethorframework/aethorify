# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Quality
      module RspecRubocop
        # Adds a descriptive comment above a class that Rails generates without one (`ApplicationRecord`,
        # `ApplicationJob`, ...), so Reek's IrresponsibleModule has nothing to report. A class that already
        # has a comment is left as it is.
        class ModuleCommentPatch
          # The text before the declaration ends with a comment line.
          COMMENT_LINE = /^[ \t]*#[^\n]*\n\z/
          # @param name [String] the class name as written in its declaration
          # @param comment [String]
          def initialize(name, comment)
            @declaration = /^(?<indent>[ \t]*)class #{Regexp.escape(name)}\b[^\n]*\n/
            @comment = comment
          end

          # @param body [String]
          # @return [String]
          def apply(body)
            body.sub(@declaration) do |line|
              match = Regexp.last_match
              COMMENT_LINE.match?(match.pre_match) ? line : "#{match[:indent]}# #{@comment}\n#{line}"
            end
          end
        end
      end
    end
  end
end
