# frozen_string_literal: true

RSpec.describe Aethorify::Support::ProcessRunner do
  describe ".capture" do
    let(:script) { "echo out; echo err >&2; sleep 0.3; exit 3" }

    it "calls the block while the command runs" do
      ticks = 0
      described_class.capture("sh", "-c", script) { ticks += 1 }
      expect(ticks).to be > 1
    end

    it "returns what the command printed when a block is given" do
      result = described_class.capture("sh", "-c", script) { nil }
      expect([result.stdout, result.stderr]).to eq(%W[out\n err\n])
    end

    it "reports the failure of the command when a block is given" do
      expect(described_class.capture("sh", "-c", script) { nil }.success).to be(false)
    end

    it "reports success when a block is given" do
      expect(described_class.capture("true") { nil }.success).to be(true)
    end
  end
end
