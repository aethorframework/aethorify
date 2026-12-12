# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Identity do
  describe ".resolve" do
    context "with a path layout" do
      let(:identity) { described_class.resolve(root: "/tmp/acme/core") }

      it "derives the alias" do
        expect(identity.app_alias).to eq("core")
      end

      it "derives the workspace" do
        expect(identity.workspace_name).to eq("acme")
      end

      it "exposes both as vars" do
        expect(identity.vars).to include(alias: "core", workspace_name: "acme")
      end
    end

    it "prefers explicit flags over path derivation" do
      identity = described_class.resolve(root: "/tmp/other/app", app_alias: "core", workspace_name: "acme")
      expect(identity).to have_attributes(app_alias: "core", workspace_name: "acme")
    end

    it "rejects invalid aliases" do
      expect { described_class.resolve(root: "/tmp/acme/Core") }.to raise_error(ArgumentError, /invalid --alias/)
    end
  end
end
