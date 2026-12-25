# frozen_string_literal: true

module Aethorify
  module Capabilities
    # Files an earlier aethorify wrote that work together and that other files of the adapter now replace
    # (`superseded:` in adapter.yml): the API reference page an app kept in its own tree before aethor-docs-engine.
    # Its files are retired (Apply::FileHistory), so `init` removes each one the app never changed. When the app
    # changed one of +paths+, `init` keeps them all, and the files they load (+loads+), and does not write the files
    # that replace them (+by+), so the app keeps the page it changed and nothing half replaces it.
    SupersededGroup = Data.define(:paths, :loads, :by) do
      class << self
        # @param group [Hash] a `superseded:` entry of adapter.yml
        # @return [SupersededGroup]
        def from(group)
          new(paths: group.fetch(:paths), loads: Array(group[:loads]), by: group.fetch(:by))
        end
      end

      # @param app [AppFiles]
      # @return [SupersededHold, nil] what `init` keeps, or nil when the app changed none of +paths+
      def hold(app)
        changed = paths.select { |path| app.changed_since_written?(path) }
        return if changed.empty?

        SupersededHold.new(changed:, paths: (paths + loads).select { |path| app.file?(path) }, by:)
      end
    end

    # A superseded group `init` keeps: the files the app changed, every file of the group the app has, and the files
    # that would replace them, which `init` does not write.
    SupersededHold = Data.define(:changed, :paths, :by) do
      # @return [Hash] the group for a tool that reads `init --dry-run --json`: its files, and the ones the app changed
      def to_h
        { paths:, changed: }
      end

      # @return [Array<String>] the files `init` does not write while it keeps the group
      def withheld
        paths + by
      end

      # @return [String] what `init` tells the operator
      def message
        [
          "init kept the files an earlier aethorify wrote, since the app changed #{changed.join(", ")}, and did not " \
          "write #{by.join(", ")}, which replace them. To move to the current ones, delete these files (and the " \
          "routes that use them) and run aethorify init again.",
          *paths.map { |path| "  - #{path}" },
        ].join("\n")
      end
    end
  end
end
