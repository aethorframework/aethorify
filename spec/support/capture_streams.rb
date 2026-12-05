# frozen_string_literal: true

# Runs a block with $stdout and $stderr captured.
module CaptureStreams
  # The value of the block and what it wrote to each stream.
  Result = Struct.new(:status, :stdout, :stderr)

  class << self
    # @return [Result] the value of the block as `status`
    def call
      original = [$stdout, $stderr]
      $stdout = StringIO.new
      $stderr = StringIO.new
      status = yield
      Result.new(status, $stdout.string, $stderr.string)
    ensure
      $stdout, $stderr = original
    end
  end
end
