# frozen_string_literal: true

require "open3"

module Aethorify
  # Runs external commands for the applicator CLI (e.g. bundle update).
  module ProcessRunner
    # stdout/stderr plus success flag from Open3.capture3.
    CaptureResult = Data.define(:success, :stdout, :stderr) do
      # @return [String]
      def strip_stdout
        stdout.strip
      end

      # @return [String] what the command printed, empty when it failed
      def successful_stdout
        success ? stdout : ""
      end

      # @return [String]
      def failure_detail
        [stderr, stdout].map { |chunk| chunk.to_s.strip }.reject(&:empty?).join("\n")
      end
    end

    module_function

    # @return [Boolean]
    def call(...)
      capture(...).success
    end

    # @return [CaptureResult]
    def capture(command, *, chdir: nil)
      Session.new(chdir:).capture(command, *)
    end

    # @return [Boolean]
    def stream(command, *, chdir: nil)
      Session.new(chdir:).stream(command, *)
    end

    # One chdir-bound Open3 session (avoids repeating command/chdir clumps).
    class Session
      class << self
        # Runs the block outside the bundle of the caller, when there is one.
        def unbundled(&)
          defined?(Bundler) ? Bundler.with_unbundled_env(&) : yield
        end
      end

      def initialize(chdir: nil)
        @chdir = chdir
      end

      def capture(command, *)
        stdout, stderr, status = self.class.unbundled { Open3.capture3(command, *, **spawn_opts) }
        CaptureResult.new(success: status.success?, stdout: stdout, stderr: stderr)
      end

      def stream(command, *)
        self.class.unbundled { system(command, *, **spawn_opts) }
      end

      private

      def spawn_opts
        @chdir ? { chdir: @chdir } : {}
      end
    end
  end
end
