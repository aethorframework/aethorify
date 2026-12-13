# frozen_string_literal: true

module Aethorify
  module Capabilities
    # A patch an adapter can undo: it extends this module and defines `.revert(body)`, which takes the
    # body its `.apply` returned and gives it back without the edit.
    module Revertible
      # The patch run backwards, for AppFiles#rewrite.
      Reverse = Data.define(:patch) do
        # @param body [String]
        # @return [String]
        def apply(body)
          patch.revert(body)
        end
      end
    end

    # What an adapter undoes, when it applies, of the other adapters of its capability the app had: the
    # gems they added and it does not, and the edits (patches) they made and it does not make. An app
    # had another adapter when it still has one of that adapter's own files as its template writes it,
    # so an app that never used it, or changed all its files, keeps its gems and edits. A gem another
    # capability's adapter declares stays.
    #
    # A patch that extends Revertible is undone; for any other, `init` warns that the edit stays. The
    # other adapter's files are removed by Capabilities.leftovers.
    class Switch
      # @param adapter [Adapter] the adapter that applies
      # @param previous [Array<Adapter>] the other adapters of its capability the app had, for the app
      # @param kept_gems [Array<String>] the gems the app's adapters of other capabilities declare
      def initialize(adapter, previous, kept_gems)
        @adapter = adapter
        @previous = previous
        @kept_gems = kept_gems
      end

      class << self
        # @param adapter [Adapter]
        # @param context [Apply::Context] the app
        # @return [Switch]
        def for(adapter, context)
          manifest = adapter.manifest
          previous =
            Capabilities
              .siblings(manifest)
              .map { |sibling| sibling.new(context) }
              .select { |sibling| Switch.used?(sibling.manifest, manifest, context) }
          new(adapter, previous, Capabilities.gems_besides(manifest.capability, context.root))
        end

        # @param other [Manifest] another adapter's
        # @param own [Manifest] the applying adapter's
        # @param context [Apply::Context]
        # @return [Boolean] whether the app has a file only the other adapter writes, as that adapter (in
        #   this or an earlier version) wrote it. A path both adapters write (the docs page) tells nothing:
        #   file_history.yml lists every adapter's template for it.
        def used?(other, own, context)
          ours = own.files.map(&:path)
          other.files.reject { |file| ours.include?(file.path) }.any? { |file| written?(file, context) }
        end

        private

        def written?(file, context)
          full = File.join(context.root, file.path)
          File.file?(full) && file.written?(File.read(full), context.vars)
        end
      end

      # @return [Array<String>] the gems to remove from the Gemfile
      def gems
        own = @adapter.manifest.gem_names
        @previous.flat_map { |sibling| sibling.manifest.gem_names }.uniq - own - @kept_gems
      end

      # @return [Hash{String => Revertible::Reverse}] the edits to undo, by app file
      def reverts
        revertible.transform_values { |patch| Revertible::Reverse.new(patch) }
      end

      # @return [Array<String>] the edits that stay, for the operator
      def warnings
        labels = @previous.map(&:label).join(", ")
        (patches.keys - revertible.keys).map { |relative| "#{relative} keeps the edits of #{labels}; review them" }
      end

      private

      # The edits of the replaced adapters the applying one does not make, by app file.
      def patches
        own = @adapter.patches
        @previous.flat_map { |sibling| sibling.patches.to_a }.reject { |relative, patch| own[relative] == patch }.to_h
      end

      def revertible
        patches.select { |_relative, patch| patch.is_a?(Revertible) }
      end
    end
  end
end
