# frozen_string_literal: true

require "erb"

require_relative "templates"

module Aethorify
  module Standardize
    # Loads a managed file template and optionally renders ERB with apply vars.
    class TemplateBody
      class << self
        # @param source [String]
        # @param vars [Hash]
        # @param templates_root [String]
        # @return [String, nil]
        def read(source, vars:, templates_root: Templates::ROOT)
          path = resolve(source, templates_root)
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

        def resolve(source, templates_root)
          return if source.to_s.empty?
          return source if Pathname.new(source).absolute?

          File.join(templates_root, source)
        end

        def stringify_keys(vars)
          normalized = vars.to_h.transform_keys(&:to_s)
          normalized["app_alias"] = normalized["alias"] if normalized.key?("alias")
          normalized
        end
      end
    end
  end
end
