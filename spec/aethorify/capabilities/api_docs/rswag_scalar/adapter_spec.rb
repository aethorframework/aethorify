# frozen_string_literal: true

require "json"

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagScalar::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:routes) { File.join(root, "config/routes.rb") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "cart", "workspace_name" => "acme" })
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

  describe "#apply, the docs page" do
    let(:expected_configuration) do
      {
        telemetry: false,
        showDeveloperTools: "never",
        hideClientButton: true,
        agent: { disabled: true },
      }
    end

    # Scalar's settings, from the OpenapiDocuments class the adapter wrote, loaded apart from this suite's constants.
    def configuration
      adapter.apply
      sandbox = Module.new
      sandbox.module_eval(File.read(File.join(root, "app/lib/openapi_documents.rb")))
      sandbox.const_get(:OpenapiDocuments)::OPTIONS
    end

    # Scalar only proxies requests in its standalone client (layout `web`); an empty proxyUrl keeps
    # Try it and auth requests going straight from the browser, whatever a later Scalar defaults to.
    it "sends requests through no proxy" do
      expect(configuration).to include(proxyUrl: "")
    end

    it "turns off telemetry, the developer tools, the client button and the AI agent" do
      expect(configuration).to include(expected_configuration)
    end
  end

  describe "#apply on an app that has the rswag_rapidoc adapter" do
    let(:rapidoc) { File.join(root, "public/rapidoc/rapidoc-min.js") }
    let(:view) { File.join(root, "app/views/docs/index.html.erb") }

    before do
      Aethorify::Capabilities::ApiDocs::RswagRapidoc::Adapter.new(context).apply
    end

    it "removes the RapiDoc copy init wrote" do
      adapter.apply
      expect(File).not_to exist(rapidoc)
    end

    it "keeps a RapiDoc copy the app changed" do
      File.write(rapidoc, "// mine\n")
      adapter.apply
      expect(File.read(rapidoc)).to eq("// mine\n")
    end

    it "replaces the RapiDoc page with the Scalar one" do
      adapter.apply
      expect(File.read(view)).to include("/scalar/standalone.js", "OpenapiDocuments.new.configuration")
    end

    it "keeps a page the app changed" do
      File.write(view, "<!-- mine -->\n")
      adapter.apply
      expect(File.read(view)).to eq("<!-- mine -->\n")
    end

    it "keeps the RapiDoc copy while it keeps the docs files, since the page still loads it" do
      File.write(view, "<!-- mine -->\n")
      adapter.apply
      expect(File).to exist(rapidoc)
    end

    it "is present once it applied and keeps the docs files" do
      File.write(view, "<!-- mine -->\n")
      adapter.apply
      expect(adapter).to be_present
    end

    it "writes Scalar next to the app's public files" do
      adapter.apply
      expect(File).to exist(File.join(root, "public/scalar/standalone.js"))
    end
  end

  describe "#apply, the docs files, which only work together" do
    let(:controller) { File.join(root, "app/controllers/docs_controller.rb") }
    let(:view) { File.join(root, "app/views/docs/index.html.erb") }
    let(:earlier_view) { Aethorify::Apply::FileHistory.versions("app/views/docs/index.html.erb").first }

    before do
      adapter.apply
      File.write(view, earlier_view)
    end

    it "updates a page the app never changed" do
      adapter.apply
      expect(File.read(view)).to include("@api_title")
    end

    it "keeps that page when the app changed the controller" do
      File.write(controller, "class DocsController < ActionController::Base; end\n")
      adapter.apply
      expect(File.read(view)).to eq(earlier_view)
    end

    it "says which file keeps them and how to take the current templates" do
      File.write(controller, "class DocsController < ActionController::Base; end\n")
      expect(adapter.warnings(adapter.apply)).to contain_exactly(
        a_string_including("the app changed app/controllers/docs_controller.rb", "run aethorify init again"),
      )
    end

    it "says it also when init leaves the adapter alone" do
      File.write(controller, "class DocsController < ActionController::Base; end\n")
      expect(adapter).to be_present.and(have_attributes(standing_warnings: [a_string_including("docs_controller")]))
    end
  end

  describe "#apply, an app that ran the rswag installers" do
    let(:initializer) { File.join(root, "config/initializers/rswag_api.rb") }

    let(:installed) do
      YAML
        .safe_load_file(Aethorify::Apply::FileHistory::FILE)
        .dig("config/initializers/rswag_api.rb", "upstream", "versions")
        .last
    end

    before do
      FileUtils.mkdir_p(File.dirname(initializer))
    end

    it "replaces the file the installer wrote" do
      File.write(initializer, installed)
      adapter.apply
      expect(File.read(initializer)).to include("AETHOR_SERVICE_DISPLAY_NAME")
    end

    it "keeps the file once the app changed it, and says what it lacks" do
      File.write(initializer, installed.sub("/swagger", "/docs"))
      expect(adapter.warnings(adapter.apply)).to include(
        a_string_including("init kept config/initializers/rswag_api.rb", "lacks swagger_filter"),
      )
    end

    it "lists what the file lacks for the tools that read init" do
      File.write(initializer, installed.sub("/swagger", "/docs"))
      expect(adapter.standing_gaps.map(&:to_h))
        .to eq([{ path: "config/initializers/rswag_api.rb", missing: %w[swagger_filter] }])
    end

    it "says nothing of a file the app changed that has what the others use" do
      File.write(initializer, %(Rswag::Api.configure { |c| c.swagger_filter = ->(_doc, _env) {} }\n))
      expect(adapter.standing_gaps).to be_empty
    end
  end

  describe "#apply, an app whose docs class still has the name it had before 0.7.2" do
    def history
      Aethorify::Apply::FileHistory
    end

    def controller
      File.join(root, "app/controllers/docs_controller.rb")
    end

    def old_class
      File.join(root, "app/lib/api_reference.rb")
    end

    def old_spec
      File.join(root, "spec/lib/api_reference_spec.rb")
    end

    def old_controller
      history.versions("app/controllers/docs_controller.rb").reverse.find { |body| body.include?("ApiReference") }
    end

    before do
      adapter.apply
      FileUtils.rm_f(File.join(root, "app/lib/openapi_documents.rb"))
      FileUtils.rm_f(File.join(root, "spec/lib/openapi_documents_spec.rb"))
      File.write(old_class, history.versions("app/lib/api_reference.rb").last)
      File.write(old_spec, history.versions("spec/lib/api_reference_spec.rb").last)
      File.write(controller, old_controller)
    end

    it "removes the old class and its spec when the app changed none of the docs files" do
      adapter.apply
      expect([File.exist?(old_class), File.exist?(old_spec)]).to eq([false, false])
    end

    it "keeps the old class the held controller still calls" do
      File.write(controller, "#{old_controller}# mine\n")
      adapter.apply
      expect(File).to exist(old_class)
    end

    it "keeps the old spec the held controller still needs" do
      File.write(controller, "#{old_controller}# mine\n")
      adapter.apply
      expect(File).to exist(old_spec)
    end

    it "leaves the docs files alone when the app changed only the old class" do
      File.write(old_class, "class ApiReference; end\n")
      adapter.apply
      expect(File.read(controller)).to eq(old_controller)
    end

    it "keeps the changed old class" do
      File.write(old_class, "class ApiReference; end\n")
      adapter.apply
      expect(File.read(old_class)).to eq("class ApiReference; end\n")
    end

    it "keeps the old class when the app changed only its spec" do
      File.write(old_spec, "# mine\n")
      adapter.apply
      expect(File).to exist(old_class)
    end

    it "says which old file the app changed" do
      File.write(old_class, "class ApiReference; end\n")
      expect(adapter.warnings(adapter.apply))
        .to contain_exactly(a_string_including("the app changed app/lib/api_reference.rb"))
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
