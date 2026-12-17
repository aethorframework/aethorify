# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:scalar) { Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter }
  let(:view) { File.join(root, "app/views/docs/index.html.erb") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  before do
    File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
    FileUtils.mkdir_p(File.join(root, "config"))
    File.write(File.join(root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  describe "MANIFEST" do
    let(:own) do
      described_class::MANIFEST
        .files
        .select { |file| file.templates == File.join(described_class::MANIFEST.dir, "templates") }
    end

    it "writes the RapiDoc script in place of Scalar's" do
      paths = described_class::MANIFEST.files.map(&:path)
      expect(paths - scalar::MANIFEST.files.map(&:path)).to eq(["public/rapidoc/rapidoc-min.js"])
    end

    it "writes its own page and its spec from its templates" do
      expect(own.map(&:path)).to contain_exactly(
        "app/views/docs/index.html.erb",
        "spec/controllers/docs_controller_spec.rb",
        "public/rapidoc/rapidoc-min.js",
      )
    end

    it "keeps the gems of rswag_scalar" do
      expect(described_class::MANIFEST.gems).to eq(scalar::MANIFEST.gems)
    end

    it "does not write Scalar" do
      expect(described_class::MANIFEST.files.map(&:path)).not_to include("public/scalar/standalone.js")
    end
  end

  describe "#apply" do
    it "renders the docs with RapiDoc" do
      adapter.apply
      expect(File.read(view)).to include("rapi-doc", "/rapidoc/rapidoc-min.js")
    end

    it "writes the files it shares with rswag_scalar" do
      adapter.apply
      expect(File).to exist(File.join(root, "spec/swagger_helper.rb"))
    end
  end

  describe "#apply on an app that has the rswag_scalar adapter" do
    before { scalar.new(context).apply }

    it "replaces the Scalar page with the RapiDoc one" do
      adapter.apply
      expect(File.read(view)).to include("rapi-doc")
    end

    it "removes the Scalar script init wrote" do
      adapter.apply
      expect(File).not_to exist(File.join(root, "public/scalar/standalone.js"))
    end

    it "keeps a page the app changed" do
      File.write(view, "<!-- mine -->\n")
      adapter.apply
      expect(File.read(view)).to eq("<!-- mine -->\n")
    end

    it "keeps the Scalar files while it keeps the docs files, since the page still loads them" do
      File.write(view, "<!-- mine -->\n")
      adapter.apply
      expect(%w[public/scalar/standalone.js public/aethor/brand.css].map { |path| File.join(root, path) })
        .to all(satisfy { |path| File.exist?(path) })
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
