# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:scalar) { Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter }
  let(:initializer) { File.join(root, "config/initializers/aethor_docs.rb") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "cart", "workspace_name" => "acme" })
  end

  before do
    File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
    FileUtils.mkdir_p(File.join(root, "config"))
    File.write(File.join(root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  describe "MANIFEST" do
    it "writes the files of rswag_scalar" do
      expect(described_class::MANIFEST.files.map(&:path)).to eq(scalar::MANIFEST.files.map(&:path))
    end

    it "writes only the engine's initializer from its own templates" do
      own = described_class::MANIFEST.files.select { |file| file.templates.start_with?(described_class::MANIFEST.dir) }
      expect(own.map(&:path)).to eq(["config/initializers/aethor_docs.rb"])
    end

    it "keeps the gems of rswag_scalar" do
      expect(described_class::MANIFEST.gems).to eq(scalar::MANIFEST.gems)
    end
  end

  describe "#apply" do
    it "draws the page with RapiDoc" do
      adapter.apply
      expect(File.read(initializer)).to include("config.viewer = :rapidoc")
    end

    it "writes the files it shares with rswag_scalar" do
      adapter.apply
      expect(File).to exist(File.join(root, "spec/requests/docs_spec.rb"))
    end
  end

  describe "#apply on an app that has the rswag_scalar adapter" do
    before { scalar.new(context).apply }

    it "turns the viewer to RapiDoc" do
      adapter.apply
      expect(File.read(initializer)).to include("config.viewer = :rapidoc")
    end

    it "keeps an initializer the app changed" do
      File.write(initializer, "# mine\n")
      adapter.apply
      expect(File.read(initializer)).to eq("# mine\n")
    end
  end

  describe "#present?" do
    it "is true once applied" do
      adapter.apply
      expect(adapter).to be_present
    end

    it "is false on an app with the Scalar adapter" do
      scalar.new(context).apply
      expect(adapter).not_to be_present
    end
  end
end
