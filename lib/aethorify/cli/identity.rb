# frozen_string_literal: true

module Aethorify
  module CLI
    # Resolves ERB vars alias + workspace_name for template rendering.
    Identity = Data.define(:app_alias, :workspace_name) do
      ALIAS_RE = /\A[a-z][a-z0-9]{1,31}\z/

      class << self
        # @param root [String]
        # @param app_alias [String, nil]
        # @param workspace_name [String, nil]
        # @return [CLI::Identity]
        # @raise [ArgumentError]
        def resolve(root:, app_alias: nil, workspace_name: nil)
          expanded = File.expand_path(root)
          resolved_alias = present(app_alias) || File.basename(expanded)
          resolved_workspace = present(workspace_name) || File.basename(File.dirname(expanded))
          validate!(resolved_alias, resolved_workspace)
          new(app_alias: resolved_alias, workspace_name: resolved_workspace)
        end

        private

        def present(value)
          text = value.to_s.strip
          text.empty? ? nil : text
        end

        def validate!(app_alias, workspace_name)
          unless app_alias.match?(ALIAS_RE)
            raise ArgumentError, "invalid --alias #{app_alias.inspect} (expected #{ALIAS_RE.inspect})"
          end
          return unless workspace_name.to_s.strip.empty?

          raise ArgumentError, "could not derive the workspace name from the parent directory of the app"
        end
      end

      # @return [Hash]
      def vars
        { alias: app_alias, app_alias: app_alias, workspace_name: workspace_name }
      end
    end
  end
end
