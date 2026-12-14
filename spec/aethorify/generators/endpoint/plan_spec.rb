# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/plan"

RSpec.describe Aethorify::Generators::Endpoint::Plan do
  subject(:plan) do
    described_class.new(
      names: names,
      fields: Aethorify::Generators::Endpoint::Fields.new([]),
      layout: Aethorify::Generators::Endpoint::Layout.new(
        class_path: [],
        file_name: "order",
        plural_file_name: "orders",
        api_version: api_version,
      ),
      app: Aethorify::Generators::Endpoint::App.new(root),
      actions: actions,
      operations: operations,
      replace_controller: false,
    )
  end

  let(:root) { Dir.mktmpdir }
  let(:actions) { %w[index create] }
  let(:api_version) { "v1" }
  let(:operations) { false }

  let(:names) do
    instance_double(
      Aethorify::Generators::Endpoint::Names,
      class_name: "Order",
      controller_class: "V1::OrdersController",
      blueprint_name: "OrderBlueprint",
      contract_name: "CreateOrderContract",
      factory_name: ":order",
      resource_type: "orders",
      schema_prefix: "Order",
      request_names: { class_name: "Order", tag: "Orders", singular: "order", plural: "orders", type: "orders" },
    )
  end

  after do
    FileUtils.remove_entry(root)
  end

  def write(path, text)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, text)
  end

  describe "#problem" do
    before { write("app/models/order.rb", "class Order; end") }

    it "is nil when the generator can run" do
      expect(plan.problem).to be_nil
    end

    context "with an unknown action" do
      let(:actions) { %w[index fly] }

      it "names the action" do
        expect(plan.problem).to start_with("unknown action: fly")
      end
    end

    context "with an API version that is not a major version" do
      let(:api_version) { "2.0" }

      it "names the version" do
        expect(plan.problem).to start_with('unknown API version "2.0"')
      end
    end

    context "with operations and no base operation" do
      let(:operations) { true }

      it "asks for aethorify init" do
        expect(plan.problem).to include("app/operations/application_operation.rb not found")
      end
    end
  end

  it "asks for the entity when the model is missing" do
    expect(plan.problem).to eq("Order not found: run `aethorify g entity Order` first")
  end

  it "has no operation files without operations" do
    expect(plan.operation_files).to eq([])
  end

  context "with operations" do
    let(:operations) { true }

    it "lists the operation and its spec per action" do
      expect(plan.operation_files.first)
        .to eq(%w[index app/operations/orders/index.rb spec/operations/orders/index_spec.rb])
    end
  end

  it "lists a contract for create only" do
    expect(plan.contract_files).to eq([%w[create app/contracts/create_order_contract.rb]])
  end

  it "keeps the schemas inline without the module" do
    expect(plan.openapi_notice).to include("spec/swagger_helper.rb does not load")
  end

  it "names the schemas when the app has the module" do
    write(Aethorify::Generators::Endpoint::App::OPENAPI_COMPONENTS, "")
    write(Aethorify::Generators::Endpoint::App::SWAGGER_HELPER, "OpenapiComponents")
    expect(plan.openapi_schemas_path).to eq("spec/openapi/orders.rb")
  end

  context "without actions" do
    let(:actions) { [] }

    it "writes no request spec" do
      expect(plan.request_spec_change).to be_nil
    end

    it "writes no controller" do
      expect(plan.controller_source).to be_nil
    end

    it "adds nothing to a controller" do
      write("app/controllers/v1/orders_controller.rb", "class V1::OrdersController\nend\n")
      expect(plan.controller_addition).to be_nil
    end
  end

  it "adds the actions to the controller that is there" do
    write("app/controllers/v1/orders_controller.rb", "class V1::OrdersController < ApplicationController\nend\n")
    expect(plan.controller_addition).to include("def index", "def create")
  end

  it "does not rewrite the controller that is there" do
    write("app/controllers/v1/orders_controller.rb", "class V1::OrdersController\nend\n")
    expect(plan.controller_source).to be_nil
  end

  it "reads routes.rb, or nothing" do
    expect(plan.routes_source).to eq("")
  end

  it "builds the resources line of the route with the actions" do
    expect(plan.route).to be_a(Aethorify::Generators::Endpoint::Route)
  end

  it "puts the route in the namespace of the version" do
    expect(plan.route_namespaces).to eq(%w[v1])
  end

  it "writes the request spec in the folder of the version" do
    expect(plan.request_spec_change.path).to eq("spec/requests/v1/orders_spec.rb")
  end

  describe "#swagger_helper_notices" do
    let(:api_version) { "v2" }

    it "reports the inline schemas and the missing document, each with its status" do
      expect(plan.swagger_helper_notices.map(&:first)).to eq(%i[inline warn])
    end
  end

  describe "#api_document_notice" do
    it "is nil for the first version, whose document is rswag's default" do
      expect(plan.api_document_notice).to be_nil
    end

    context "with another version" do
      let(:api_version) { "v2" }

      it "asks for its document when swagger_helper.rb lacks it" do
        expect(plan.api_document_notice).to include("has no v2/swagger.yaml")
      end

      it "is nil when swagger_helper.rb declares it" do
        write(
          Aethorify::Generators::Endpoint::App::SWAGGER_HELPER,
          %(config.openapi_specs = { "v2/swagger.yaml" => {} }),
        )
        expect(plan.api_document_notice).to be_nil
      end

      it "sends the request spec to that document" do
        expect(plan.request_spec_change.updated)
          .to include(%(RSpec.describe "/v2/orders", openapi_spec: "v2/swagger.yaml"))
      end
    end

    context "with another version, when swagger_helper.rb derives the documents from spec/requests/v*/" do
      let(:api_version) { "v2" }

      before do
        write(Aethorify::Generators::Endpoint::App::SWAGGER_HELPER, "API_VERSIONS = %w[v1].freeze\n")
      end

      it "asks for nothing, since the folder of the spec adds the version" do
        expect(plan.api_document_notice).to be_nil
      end

      it "leaves the document out of the request spec, which its folder decides" do
        expect(plan.request_spec_change.updated).to include(%(RSpec.describe "/v2/orders" do))
      end
    end
  end

  describe "#route_changes" do
    def write_routes(body)
      FileUtils.mkdir_p(File.join(root, "config"))
      File.write(File.join(root, "config/routes.rb"), body)
    end

    it "adds a resources line when routes.rb has none" do
      write_routes("Rails.application.routes.draw do\nend\n")
      expect(plan.route_changes).to eq(["resources :orders, only: %i[index create]", nil])
    end

    it "extends the resources line the version has" do
      write_routes("Rails.application.routes.draw do\n  namespace :v1 do\n    resources :orders, only: %i[index]\n  end\nend\n")
      expect(plan.route_changes).to eq(
        [nil, "Rails.application.routes.draw do\n  namespace :v1 do\n    resources :orders, only: %i[index create]\n  end\nend\n"]
      )
    end

    it "adds a line when only an unversioned route has the resource" do
      write_routes("Rails.application.routes.draw do\n  resources :orders, only: %i[index]\nend\n")
      expect(plan.route_changes).to eq(["resources :orders, only: %i[index create]", nil])
    end
  end
end
