# frozen_string_literal: true

require "open3"

module Aethorify
  module Support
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

        # @return [String] the first line of {#failure_detail}: for a Ruby that crashed, the error
        #   itself (e.g. a missing gem) without its backtrace
        def failure_headline
          failure_detail.lines.first.to_s.strip
        end

        # @param error [Class] the exception to raise when the command failed
        # @param command [String] how to name the command in the message
        # @return [String] what the command printed
        def stdout_or_raise(error, command)
          return stdout if success

          raise error, "could not run #{command}: #{failure_headline}"
        end
      end

      module_function

      # @return [Boolean]
      def call(...)
        capture(...).success
      end

      # @yield called about every {Session::TICK} seconds while the command runs
      # @return [CaptureResult]
      # @param options [Hash] +chdir:+ and +env:+ (variables added to the environment of the command)
      def capture(command, *, **options, &)
        Session.new(**options).capture(command, *, &)
      end

      # @return [Boolean]
      def stream(command, *, **options)
        Session.new(**options).stream(command, *)
      end

      # One chdir-bound Open3 session (avoids repeating command/chdir clumps).
      class Session
        class << self
          # Runs the block outside the bundle of the caller, when there is one.
          def unbundled(&)
            defined?(Bundler) ? Bundler.with_unbundled_env(&) : yield
          end
        end

        # Seconds between the calls of the block given to {#capture}.
        TICK = 0.1

        def initialize(chdir: nil, env: {})
          @chdir = chdir
          @env = env
        end

        def capture(command, *, &tick)
          return capture_quietly(command, *) unless tick

          stdout, stderr, status = self.class.unbundled { capture_ticking(command, *, &tick) }
          CaptureResult.new(success: status.success?, stdout: stdout, stderr: stderr)
        end

        def stream(command, *)
          self.class.unbundled { system(@env, command, *, **spawn_opts) }
        end

        private

        def capture_quietly(command, *)
          stdout, stderr, status = self.class.unbundled { Open3.capture3(@env, command, *, **spawn_opts) }
          CaptureResult.new(success: status.success?, stdout: stdout, stderr: stderr)
        end

        # Like Open3.capture3, but calls +tick+ while it waits for the output.
        def capture_ticking(command, *, &tick)
          Open3.popen3(@env, command, *, **spawn_opts) do |stdin, out, err, waiter|
            stdin.close
            out_text, err_text = Collector.new([out, err]).call(TICK, &tick)
            [out_text, err_text, waiter.value]
          end
        end

        def spawn_opts
          @chdir ? { chdir: @chdir } : {}
        end
      end

      # Reads several streams to their end, calling a block between reads.
      class Collector
        def initialize(streams)
          @open = streams.dup
          @buffers = streams.to_h { |stream| [stream, +""] }
        end

        # @return [Array<String>] what each stream printed, in order
        def call(interval)
          until @open.empty?
            yield
            ready, = IO.select(@open, nil, nil, interval)
            ready&.each { |stream| read(stream) }
          end
          @buffers.values
        end

        private

        def read(stream)
          @buffers.fetch(stream) << stream.read_nonblock(65_536)
        rescue IO::WaitReadable
          nil
        rescue EOFError
          @open.delete(stream)
        end
      end
    end
  end
end
