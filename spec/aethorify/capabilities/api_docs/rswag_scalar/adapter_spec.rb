# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter do
  include RoutesBody
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:routes) { File.join(root, "config/routes.rb") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "cart", "workspace_name" => "acme" })
  end

  def app_file(path)
    File.join(root, path)
  end

  def api_mount
    %(mount Rswag::Api::Engine => "/api-docs")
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
    it "mounts rswag-api and, last, the docs engine at the root" do
      adapter.apply
      expect(File.read(routes)).to eq(draw(api_mount, %(mount AethorDocs::Engine => "/")))
    end

    it "draws the page with Scalar" do
      adapter.apply
      expect(File.read(app_file("config/initializers/aethor_docs.rb"))).to include("config.viewer = :scalar")
    end

    it "writes the request spec of the page" do
      adapter.apply
      expect(File.read(app_file("spec/requests/docs_spec.rb"))).to include("get(aethor_docs.root_path)")
    end

    it "adds the docs engine to the Gemfile" do
      adapter.apply
      expect(File.read(File.join(root, "Gemfile"))).to include(%(gem "aethor-docs-engine", "~> 0.1.1"))
    end

    it "writes no page of its own" do
      adapter.apply
      expect(%w[app/controllers app/views public].select { |dir| Dir.exist?(app_file(dir)) }).to be_empty
    end

    it "is present once it applied" do
      adapter.apply
      expect(adapter).to be_present
    end
  end

  # An app set up by 0.8.0 or earlier, with the page in its own tree, as the last of those versions wrote it.
  describe "#apply, an app with the page an earlier aethorify wrote" do
    let(:page) { described_class::MANIFEST.superseded.first.then { |group| group.paths + group.loads } }
    let(:controller) { app_file("app/controllers/docs_controller.rb") }
    let(:skin) { app_file("public/scalar/aethor.js") }

    before do
      page.reject { |path| path.include?("api_reference") }.each do |path|
        body = Aethorify::Apply::FileHistory.versions(path).last or next
        FileUtils.mkdir_p(File.dirname(app_file(path)))
        File.binwrite(app_file(path), body)
      end
      File.write(routes, draw(api_mount, %(root "docs#index")))
    end

    it "removes the files of the page the app never changed" do
      adapter.apply
      expect(page.select { |path| File.exist?(app_file(path)) }).to be_empty
    end

    it "removes the directories the page leaves empty" do
      adapter.apply
      expect(%w[app/views/docs public/scalar public/aethor].select { |dir| Dir.exist?(app_file(dir)) }).to be_empty
    end

    it "gives the page's root to the engine" do
      adapter.apply
      expect(File.read(routes)).to eq(draw(api_mount, %(mount AethorDocs::Engine => "/")))
    end

    it "keeps a file the page loads that the app changed" do
      File.write(skin, "// mine\n")
      adapter.apply
      expect(File.read(skin)).to eq("// mine\n")
    end

    context "when the app changed the controller" do
      before do
        File.write(controller, "class DocsController < ActionController::Base; end\n")
      end

      it "keeps the page, and the files it loads" do
        adapter.apply
        kept = [controller, skin, app_file("app/views/docs/index.html.erb")]
        expect(kept.reject { |path| File.exist?(path) }).to be_empty
      end

      it "keeps the page's root and does not mount the engine" do
        adapter.apply
        expect(File.read(routes)).to eq(draw(api_mount, %(root "docs#index")))
      end

      it "writes neither the engine's initializer nor its request spec" do
        adapter.apply
        engine = %w[config/initializers/aethor_docs.rb spec/requests/docs_spec.rb]
        expect(engine.select { |path| File.exist?(app_file(path)) }).to be_empty
      end

      it "says which file keeps the page and how to move to the engine" do
        expect(adapter.warnings(adapter.apply)).to contain_exactly(
          a_string_including("the app changed app/controllers/docs_controller.rb", "did not write config/initializers"),
        )
      end

      it "says it also when init leaves the adapter alone" do
        adapter.apply
        expect(adapter).to be_present.and(have_attributes(standing_warnings: [a_string_including("docs_controller")]))
      end
    end

    it "keeps the page when the app changed the class it had before 0.7.2" do
      File.write(app_file("app/lib/api_reference.rb"), "class ApiReference; end\n")
      adapter.apply
      expect(File).to exist(controller)
    end
  end

  describe "#apply, an app that ran the rswag installers" do
    let(:rswag_initializer) { app_file("config/initializers/rswag_api.rb") }

    let(:installed) do
      YAML
        .safe_load_file(Aethorify::Apply::FileHistory::FILE)
        .dig("config/initializers/rswag_api.rb", "upstream", "versions")
        .last
    end

    before do
      FileUtils.mkdir_p(File.dirname(rswag_initializer))
    end

    it "replaces the file the installer wrote" do
      File.write(rswag_initializer, installed)
      adapter.apply
      expect(File.read(rswag_initializer)).to include("AETHOR_SERVICE_DISPLAY_NAME")
    end

    it "keeps the file once the app changed it, and says what it lacks" do
      File.write(rswag_initializer, installed.sub("/swagger", "/docs"))
      expect(adapter.warnings(adapter.apply)).to include(
        a_string_including("init kept config/initializers/rswag_api.rb", "lacks swagger_filter"),
      )
    end

    it "lists what the file lacks for the tools that read init" do
      File.write(rswag_initializer, installed.sub("/swagger", "/docs"))
      expect(adapter.standing_gaps.map(&:to_h))
        .to eq([{ path: "config/initializers/rswag_api.rb", missing: %w[swagger_filter] }])
    end

    it "says nothing of a file the app changed that has what the others use" do
      File.write(rswag_initializer, %(Rswag::Api.configure { |c| c.swagger_filter = ->(_doc, _env) {} }\n))
      expect(adapter.standing_gaps).to be_empty
    end
  end

  describe "#warnings" do
    it "says the page is at /docs when the app has its own root" do
      File.write(routes, draw(%(root "home#index")))
      expect(adapter.warnings(adapter.apply))
        .to eq(["The app has its own root route, so the API reference is mounted at /docs"])
    end

    it "says nothing when the root is free" do
      expect(adapter.warnings(adapter.apply)).to be_empty
    end
  end
end
