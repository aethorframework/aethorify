# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Automation::LefthookGithubActions::Actions::Breaking do
  describe ".soft_skip?" do
    subject(:reason) do
      described_class.soft_skip?(action: action, to_major: to_major, workflow_body: body)
    end

    let(:from_major) { 4 }
    let(:to_major) { 7 }
    let(:action) { "actions/checkout" }
    let(:body) { "on: pull_request\n" }

    it { is_expected.to be_nil }

    context "with pull_request_target" do
      let(:body) { "on: pull_request_target\n" }

      it { is_expected.to include("pull_request_target") }
    end

    context "with setup-buildx install input" do
      let(:action) { "docker/setup-buildx-action" }
      let(:from_major) { 3 }
      let(:to_major) { 4 }

      let(:body) do
        <<~YAML
          - uses: docker/setup-buildx-action@v3
            with:
              install: true
        YAML
      end

      it { is_expected.to include("install") }
    end
  end
end
