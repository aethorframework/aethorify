# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Guides::Agents::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:readme) { File.join(root, "README.md") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  describe "#apply" do
    it "documents the operations in the standards" do
      adapter.apply
      expect(File.read(File.join(root, "doc/standards.md"))).to include("dry-operation").and(include("render_result"))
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
end
