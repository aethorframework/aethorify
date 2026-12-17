# frozen_string_literal: true

RSpec.describe Aethorify::Apply::PathOutcome do
  describe "#to_change" do
    it "reads a changed file as an update" do
      expect(described_class.changed("Dockerfile.dev").to_change).to eq(path: "Dockerfile.dev", action: "update")
    end

    it "reads a removed file as a removal" do
      expect(described_class.removed("doc/context.md").to_change).to eq(path: "doc/context.md", action: "remove")
    end
  end
end
