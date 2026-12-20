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
      # @return [Hold, nil] what `init` leaves alone, or nil when it may update the group
      def hold(files, app)
        changed = files.select { |file| paths.include?(file.path) && file.changed_by?(app) }.map(&:path)
        Hold.new(changed:, paths:) unless changed.empty? || changed.size == paths.size
      end

      # @param omit [Array<String>] app paths a manifest does not write
      # @return [FileGroup, nil] the group without them, or nil when fewer than two are left
      def without(omit)
        kept = paths - omit
        with(paths: kept) if kept.size > 1
      end
    end

    # A group `init` leaves alone: the files the app changed, and every file of the group.
    Hold = Data.define(:changed, :paths) do
      # @return [Hash] the group for a tool that reads `init --dry-run --json`: its files, and the ones the app changed
      def to_h
        { paths:, changed: }
      end

      # @return [String] what `init` tells the operator
      def message
        "#{paths.join(", ")} only work together, and the app changed #{changed.join(", ")}: init leaves " \
          "them as they are. To take the current templates, delete them and run aethorify init again, or " \
          "bring the app's changes into the templates of this version"
      end
    end
  end
end
