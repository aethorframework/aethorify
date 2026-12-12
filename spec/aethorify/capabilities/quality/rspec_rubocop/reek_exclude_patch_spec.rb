# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Quality::RspecRubocop::ReekExcludePatch do
  describe ".apply" do
    let(:required_block) do
      <<~YAML
        exclude_paths:
          - db/
          - vendor/bundle/
          - tmp/
          - log/
          - coverage/
          - node_modules/
          - lib/generators/
      YAML
    end

    it "excludes the Aethor generators that init installs" do
      expect(described_class.apply("")).to include("  - lib/generators/\n")
    end

    it "appends missing noise paths under an existing exclude_paths list" do
      body = <<~YAML
        exclude_paths:
          - db/
      YAML
      expect(described_class.apply(body)).to eq(required_block)
    end

    context "when all required paths are already listed" do
      it "leaves the body unchanged" do
        expect(described_class.apply(required_block)).to eq(required_block)
      end
    end

    context "when only some required paths are listed" do
      let(:body) { "exclude_paths:\n  - db/\n  - vendor/bundle/\n  - tmp/\n" }

      it "appends the missing ones" do
        expect(described_class.apply(body)).to eq(required_block)
      end
    end

    context "when exclude_paths is absent" do
      let(:body) { "detectors:\n  IrresponsibleModule:\n    enabled: false\n" }

      let(:expected) do
        <<~YAML
          detectors:
            IrresponsibleModule:
              enabled: false
          #{required_block.chomp}
        YAML
      end

      it "appends the full exclude_paths block" do
        expect(described_class.apply(body)).to eq(expected)
      end
    end
  end
end
