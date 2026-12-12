# frozen_string_literal: true

require "erb"

module Aethorify
  module Apply
    # Loads a managed file template (an absolute path, from an adapter manifest) and renders ERB with
    # apply vars.
    class TemplateBody
      class << self
        # @param path [String, nil]
        # @param vars [Hash]
        # @return [String, nil]
        def read(path, vars:)
          return unless path && File.file?(path)

          raw = File.read(path)
          path.end_with?(".erb") ? render_erb(raw, vars) : raw
        end

        # @param raw [String] an ERB template
        # @param vars [Hash]
        # @return [String]
        def render_erb(raw, vars)
          ERB.new(raw, trim_mode: "-").result_with_hash(stringify_keys(vars))
        end

        private

        def stringify_keys(vars)
          normalized = vars.to_h.transform_keys(&:to_s)
          normalized["app_alias"] = normalized["alias"] if normalized.key?("alias")
          normalized
        end
      end
    end
  end
end
