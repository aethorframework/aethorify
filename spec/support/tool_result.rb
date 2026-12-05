# frozen_string_literal: true

# Results of external commands, as `ProcessRunner.capture` returns them.
module ToolResult
  module_function

  # @return [Aethorify::ProcessRunner::CaptureResult]
  def ok(stdout = "")
    Aethorify::ProcessRunner::CaptureResult.new(success: true, stdout: stdout, stderr: "")
  end

  # @return [Aethorify::ProcessRunner::CaptureResult]
  def failed(detail = "")
    Aethorify::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: detail)
  end
end
