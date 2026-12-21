# frozen_string_literal: true

require "json"

module Aethorify
  module CLI
    # Reports a dry run of `init` as one JSON document (`aethorify init --dry-run --json`), for tools
    # that read it. It has the interface of {Reporter}, prints nothing else, and writes the document
    # when `init` finishes.
    #
    #   {
    #     "version": 1,
    #     "adapters": [
    #       {
    #         "adapter": "container/docker",
    #         "status": "missing",
    #         "changes": [
    #           {
    #             "path": "Dockerfile.dev",
    #             "action": "update",
    #           },
    #         ],
    #       },
    #     ],
    #     "warnings": [],
    #     "holds": [
    #       {
    #         "adapter": "api_docs/rswag_scalar",
    #         "paths": ["app/controllers/docs_controller.rb"],
    #         "changed": ["app/controllers/docs_controller.rb"],
    #       },
    #     ],
    #     "gaps": [
    #       {
    #         "adapter": "api_docs/rswag_scalar",
    #         "path": "spec/swagger_helper.rb",
    #         "missing": ["OpenapiComponents"],
    #       },
    #     ],
    #   }
    #
    # +missing+ is an adapter `init` would apply, +present+ one it leaves alone. A hold is a group of files
    # that only work together, which `init` leaves as they are because the app changed the ones in
    # +changed+. A gap is a file `init` keeps because the app changed it, which lacks the names in
    # +missing+ that the files `init` writes use. +version+ changes only when a key is removed or changes meaning.
    class JsonReporter
      VERSION = 1

      # @param io [IO]
      def initialize(io: $stdout)
        @io = io
        @adapters = []
        @warnings = []
        # What `init` lists apart from the warnings, by key of the document.
        @lists = { holds: [], gaps: [] }
      end

      # @param _message [String]
      def run(_message); end

      # @param label [String] e.g. `api_docs/rswag_scalar`
      def capability_running(label)
        add(label, "missing")
      end

      # @param label [String]
      def capability_running_forced(label)
        add(label, "missing")
      end

      # @param label [String]
      def capability_skipped(label)
        add(label, "present")
      end

      # @param report [Apply::Report]
      def report(report)
        @adapters.last[:changes].concat(report.changed.map(&:to_change))
      end

      # @param message [String]
      def warn(message)
        @warnings << message
      end

      # @param _message [String]
      def error(_message); end

      # @param label [String] the adapter
      # @param holds [Array<Capabilities::Hold>]
      def holds(label, holds)
        @lists[:holds].concat(holds.map { |hold| hold.to_h.merge(adapter: label) })
      end

      # @param label [String] the adapter
      # @param gaps [Array<Capabilities::Gap>]
      def gaps(label, gaps)
        @lists[:gaps].concat(gaps.map { |gap| gap.to_h.merge(adapter: label) })
      end

      # Writes the document: `init` calls it last.
      #
      # @param _message [String]
      def ok(_message)
        @io.puts(JSON.generate(version: VERSION, adapters: @adapters, warnings: @warnings, **@lists))
      end

      private

      def add(label, status)
        @adapters << { adapter: label, status: status, changes: [] }
      end
    end
  end
end
