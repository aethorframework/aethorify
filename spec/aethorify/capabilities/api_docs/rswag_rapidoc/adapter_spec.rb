# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:routes) { File.join(root, "config/routes.rb") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  before do
    File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
    FileUtils.mkdir_p(File.dirname(routes))
    File.write(routes, "Rails.application.routes.draw do\nend\n")
  end

  describe "#ready_error" do
    it "needs the routes" do
      FileUtils.rm_f(routes)
      expect(adapter.ready_error).to eq(:missing_routes)
    end
  end

  describe "#apply" do
    it "mounts the docs at the root" do
      adapter.apply
      expect(File.read(routes)).to include(%(mount Rswag::Api::Engine => "/api-docs"), %(root "docs#index"))
    end
  end

  describe "#warnings" do
    it "warns when the app has its own root" do
      File.write(routes, %(Rails.application.routes.draw do\n  root "home#index"\nend\n))
      expect(adapter.warnings(adapter.apply)).to eq(["Root route is occupied; docs mount may need manual routes edit"])
    end

    it "says nothing when the root is free" do
      expect(adapter.warnings(adapter.apply)).to be_empty
    end
  end
end
