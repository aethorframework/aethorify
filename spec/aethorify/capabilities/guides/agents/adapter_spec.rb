# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Guides::Agents::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:readme) { File.join(root, "README.md") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  describe "#apply" do
    let(:documents) do
      %w[docs/architecture.md docs/workflows/README.md docs/workflows/finishing-a-task.md doc/context.md]
    end

    it "documents the operations in the standards" do
      adapter.apply
      expect(File.read(File.join(root, "docs/agents/standards.md")))
        .to include("dry-operation").and(include("render_result"))
    end

    it "writes the architecture, the workflows and no context file" do
      adapter.apply
      expect(documents.map { |path| File.exist?(File.join(root, path)) }).to eq([true, true, true, false])
    end

    it "writes a README named after the app when there is none" do
      adapter.apply
      expect(File.read(readme)).to start_with("# core\n").and(include("workspace"))
    end

    it "replaces the stub Rails writes" do
      File.write(readme, "# README\n\nThis README would normally document whatever steps are necessary.\n")
      adapter.apply
      expect(File.read(readme)).to include("## API documentation", "aethorify g resource", "rswag:specs:swaggerize")
    end

    it "leaves a README the operator wrote" do
      File.write(readme, "# Billing\n\nOwns invoices.\n")
      adapter.apply
      expect(File.read(readme)).to eq("# Billing\n\nOwns invoices.\n")
    end
  end

  describe "#warnings" do
    let(:old) { File.join(root, "doc/context.md") }

    it "says nothing when the app has no doc/ file of an earlier aethorify" do
      expect(adapter.warnings(adapter.apply)).to eq([])
    end

    it "names each doc/ file an earlier aethorify wrote that the app changed" do
      FileUtils.mkdir_p(File.dirname(old))
      File.write(old, "# Sprint\n\nMy goals\n")
      expect(adapter.warnings(adapter.apply)).to eq(
        ["doc/context.md is no longer used: plans/ and docs/workflows/finishing-a-task.md replace it, then delete it"]
      )
    end
  end
end
