# frozen_string_literal: true

# Results of external commands, as `Support::ProcessRunner.capture` returns them.
module ToolResult
  module_function

  # @return [Aethorify::Support::ProcessRunner::CaptureResult]
  def ok(stdout = "")
    Aethorify::Support::ProcessRunner::CaptureResult.new(success: true, stdout: stdout, stderr: "")
  end

  # @return [Aethorify::Support::ProcessRunner::CaptureResult]
  def failed(detail = "")
    Aethorify::Support::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: detail)
  end
end
