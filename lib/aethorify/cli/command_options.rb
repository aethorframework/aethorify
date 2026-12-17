# frozen_string_literal: true

module Aethorify
  module CLI
    # Shared applicator flags from the CLI (`--dry-run`, `-v`, `--force`).
    #
    # Uses symbols (not booleans) so callers and Reek stay free of flag parameters:
    # - `mode`: +:apply+ or +:dry_run+
    # - `verbosity`: +:quiet+ or +:verbose+
    # - `scope`: +:gaps+ (only missing domains) or +:force+ (re-run all)
    # - `output`: +:text+ (status lines) or +:json+ (one document, only with a dry run)
    CommandOptions = Data.define(:mode, :verbosity, :scope, :output) do
      def initialize(mode:, verbosity:, scope:, output: :text)
        super
      end

      class << self
        # @return [CLI::CommandOptions]
        def defaults
          new(mode: :apply, verbosity: :quiet, scope: :gaps)
        end
      end

      # @return [Boolean]
      def json?
        output == :json
      end

      # @return [Boolean]
      def dry_run?
        mode == :dry_run
      end

      # @return [Boolean]
      def verbose?
        verbosity == :verbose
      end

      # @return [Boolean]
      def force?
        scope == :force
      end
    end
  end
end
