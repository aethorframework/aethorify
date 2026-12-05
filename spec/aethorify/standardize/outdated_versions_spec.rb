# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::OutdatedVersions do
  describe ".parse" do
    it "maps gem names to newest versions" do
      stdout = <<~OUT
        auth0 (newest 6.1.0, installed 5.20.0, requested ~> 5.18)
        rails (newest 8.0.2, installed 7.1.0, requested ~> 7.1)
      OUT
      expect(described_class.parse(stdout)).to eq("auth0" => "6.1.0", "rails" => "8.0.2")
    end

    context "when stdout is empty or up to date" do
      it "returns an empty hash" do
        expect(described_class.parse("Bundle up to date!\n")).to eq({})
      end
    end

    context "when a newest token is not semver-like" do
      it "skips that gem" do
        stdout = "foo (newest weird, installed 1.0.0, requested ~> 1.0)\n"
        expect(described_class.parse(stdout)).to eq({})
      end
    end
  end
end
