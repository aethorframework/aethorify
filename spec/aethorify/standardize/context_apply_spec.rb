# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::ContextApply do
  include TmpRoot

  subject(:apply) { described_class.new(context) }

  let(:context) do
    Aethorify::Standardize::ApplyContext.new(
      root: root,
      mode: :apply,
      vars: { "app_alias" => "core", "workspace_name" => "acme" }
    )
  end

  describe "#report" do
    let(:operation) { File.read(File.join(root, "app/operations/application_operation.rb")) }

    before do
      File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
      apply.report
    end

    it "writes ApplicationOperation on dry-operation" do
      expect(operation).to include("class ApplicationOperation < Dry::Operation")
    end

    it "gives ApplicationOperation the ActiveRecord transaction" do
      expect(operation).to include("Dry::Operation::Extensions::ActiveRecord")
    end

    it "writes ApplicationOrganizer on ApplicationOperation" do
      expect(File.read(File.join(root, "app/operations/application_organizer.rb")))
        .to include("class ApplicationOrganizer < ApplicationOperation")
    end

    it "writes the immutable OperationContext" do
      expect(File.read(File.join(root, "app/operations/operation_context.rb"))).to include("class OperationContext")
    end

    it "gives operations expects and promises" do
      expect(operation).to include("def expects(*keys)").and(include("def promises(*keys)"))
    end

    it "adds the dry-operation gem" do
      expect(File.read(File.join(root, "Gemfile"))).to include(%(gem "dry-operation", "~> 1.0"\n))
    end

    it "does not write the Waterfall extension" do
      expect(File).not_to exist(File.join(root, "vendor/waterfall.rb"))
    end

    it "documents the operations in the standards" do
      expect(File.read(File.join(root, "doc/standards.md"))).to include("dry-operation").and(include("render_result"))
    end

    it "writes a README named after the app when there is none" do
      expect(File.read(File.join(root, "README.md"))).to start_with("# core\n").and(include("workspace"))
    end
  end

  describe "#report with a README" do
    let(:readme) { File.join(root, "README.md") }

    before do
      File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
    end

    it "replaces the stub Rails writes" do
      File.write(readme, "# README\n\nThis README would normally document whatever steps are necessary.\n")
      apply.report
      expect(File.read(readme)).to include("## API documentation", "aethorify g resource", "rswag:specs:swaggerize")
    end

    it "leaves a README the operator wrote" do
      File.write(readme, "# Billing\n\nOwns invoices.\n")
      apply.report
      expect(File.read(readme)).to eq("# Billing\n\nOwns invoices.\n")
    end
  end
end
