# frozen_string_literal: true

# Stub ProcessRunner for GitRepo-backed bump/release specs.
class FakeGitRunner
  EMPTY = Aethorify::ProcessRunner::CaptureResult.new(success: true, stdout: "", stderr: "").freeze
  FAIL = Aethorify::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: "").freeze

  class << self
    # @return [Aethorify::ProcessRunner::CaptureResult] a successful result with +stdout+
    def success(stdout)
      return EMPTY if stdout.empty?

      Aethorify::ProcessRunner::CaptureResult.new(success: true, stdout: stdout, stderr: "")
    end
  end

  def initialize(log = nil, branch: "main", porcelain: "", inside: "true")
    @log = log
    @branch = branch
    @porcelain = porcelain
    @inside = inside
  end

  def capture(command, *args, **)
    @log&.<<([command, *args])
    response_for(args)
  end

  private

  def response_for(args)
    case args
    in ["rev-parse", "--is-inside-work-tree"] then ok(@inside)
    in ["branch", "--show-current"] then ok(@branch)
    in ["status", "--porcelain"] then ok(@porcelain)
    in ["rev-parse", "-q", "--verify", *] then FAIL
    in ["ls-remote", "--tags", *] then EMPTY
    else EMPTY
    end
  end

  def ok(stdout)
    self.class.success(stdout)
  end
end
