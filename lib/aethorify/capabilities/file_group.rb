# frozen_string_literal: true

module Aethorify
  module Capabilities
    # Files of an adapter that only work together, such as a controller, the view it renders and its spec
    # (`together:` in adapter.yml). `init` updates them together: when the app changed some of them and not
    # all, it leaves the whole group as it is and says so, instead of updating the others to templates that
    # expect the current version of the ones it keeps.
    FileGroup = Data.define(:paths) do
      # @param files [Array<ManifestFile>] the files of the manifest
      # @param app [AppFiles]
      # @param moved [Hash{String => String}] the files the app changed at the path they had before they were
      #   renamed, with their path now: one of this group counts as the group's file the app changed
      # @return [Hold, nil] what `init` leaves alone, or nil when it may update the group
      def hold(files, app, moved = {})
        own = files.select { |file| file.changed_by?(app) }.map(&:path) & paths
        changed = own + renamed_in(moved)
        Hold.new(changed:, paths: paths | changed) unless changed.empty? || own.size == paths.size
      end

      # @param omit [Array<String>] app paths a manifest does not write
      # @return [FileGroup, nil] the group without them, or nil when fewer than two are left
      def without(omit)
        kept = paths - omit
        with(paths: kept) if kept.size > 1
      end

      private

      def renamed_in(moved)
        moved.filter_map { |old, new| old if paths.include?(new) }
      end
    end

    # A group `init` leaves alone: the files the app changed, and every file of the group.
    Hold = Data.define(:changed, :paths) do
      # @return [Hash] the group for a tool that reads `init --dry-run --json`: its files, and the ones the app changed
      def to_h
        { paths:, changed: }
      end

      # @return [Array<String>] the files `init` does not write while it leaves the group alone
      def withheld
        paths
      end

      # @return [String] what `init` tells the operator
      def message
        [
          "init left these files as they are: they only work together, and the app changed #{changed.join(", ")}. " \
          "To update them, delete them and run aethorify init again, or copy the changes of the current " \
          "templates into them by hand.",
          *paths.map { |path| "  - #{path}" },
        ].join("\n")
      end
    end
  end
end
