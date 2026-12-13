# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Latest do
  let(:versions) { [[3, 12, 0], [4, 0, 0], [4, 2, 2], [4, 3, 0], [4], [5, 0, 1]] }
  let(:latest) { described_class.new(resolver: ->(_action) { versions }) }

  describe "#major_for" do
    let(:calls) { [] }

    let(:cached) do
      described_class.new(resolver: lambda { |name|
        calls << name
        versions
      })
    end

    it "returns the newest major" do
      expect(cached.major_for("docker/setup-buildx-action")).to eq(5)
    end

    it "resolves once per action" do
      2.times { cached.major_for("docker/setup-buildx-action") }
      expect(calls).to eq(["docker/setup-buildx-action"])
    end

    it "returns nil when the resolver finds nothing" do
      expect(described_class.new(resolver: ->(_action) {}).major_for("a/b")).to be_nil
    end
  end

  describe "#versions_for" do
    it "returns every version the resolver reports" do
      expect(latest.versions_for("a/b")).to eq(versions)
    end

    it "returns an empty list when the resolver finds nothing" do
      expect(described_class.new(resolver: ->(_action) {}).versions_for("a/b")).to eq([])
    end
  end

  describe "default remote resolver" do
    subject(:remote) { described_class.new }

    let(:ls_remote_output) do
      <<~OUT
        aaa\trefs/tags/v3.12.0
        bbb\trefs/tags/v4.0.0
        ccc\trefs/tags/v4
        ddd\trefs/tags/v5.0.0-rc1
        eee\trefs/tags/v4.0.0^{}
      OUT
    end

    before do
      allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(
        Aethorify::Support::ProcessRunner::CaptureResult.new(success: true, stdout: ls_remote_output, stderr: "")
      )
    end

    it "ignores pre-releases when picking the newest major" do
      expect(remote.major_for("docker/setup-buildx-action")).to eq(4)
    end

    it "parses stable versions from git ls-remote tag lines" do
      expect(remote.versions_for("docker/setup-buildx-action")).to contain_exactly([3, 12, 0], [4, 0, 0], [4])
    end

    it "lists tags of the action repository" do
      remote.versions_for("docker/setup-buildx-action")
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture)
        .with("git", "ls-remote", "--tags", "https://github.com/docker/setup-buildx-action.git")
    end
  end
end
