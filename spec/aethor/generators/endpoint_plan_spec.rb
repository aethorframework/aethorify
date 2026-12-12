# frozen_string_literal: true

require_relative "../../../lib/generators/aethor/endpoint/endpoint_plan"

RSpec.describe Aethor::Generators::EndpointPlan do
  subject(:plan) do
    described_class.new(
      names: names,
      fields: Aethor::Generators::EndpointFields.new([]),
      layout: Aethor::Generators::EndpointLayout.new(class_path: [], file_name: "order", plural_file_name: "orders"),
      app: Aethor::Generators::EndpointApp.new(root),
      actions: actions,
      operations: operations,
      replace_controller: false,
    )
  end

  let(:root) { Dir.mktmpdir }
  let(:actions) { %w[index create] }
  let(:operations) { false }

  let(:names) do
    instance_double(
      Aethor::Generators::EndpointNames,
      class_name: "Order",
      controller_class: "OrdersController",
      blueprint_name: "OrderBlueprint",
      contract_name: "CreateOrderContract",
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
    write(Aethor::Generators::EndpointApp::OPENAPI_COMPONENTS, "")
    write(Aethor::Generators::EndpointApp::SWAGGER_HELPER, "OpenapiComponents")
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
      write("app/controllers/orders_controller.rb", "class OrdersController\nend\n")
      expect(plan.controller_addition).to be_nil
    end
  end

  it "adds the actions to the controller that is there" do
    write("app/controllers/orders_controller.rb", "class OrdersController < ApplicationController\nend\n")
    expect(plan.controller_addition).to include("def index", "def create")
  end

  it "does not rewrite the controller that is there" do
    write("app/controllers/orders_controller.rb", "class OrdersController\nend\n")
    expect(plan.controller_source).to be_nil
  end

  it "reads routes.rb, or nothing" do
    expect(plan.routes_source).to eq("")
  end

  it "builds the resources line of the route with the actions" do
    expect(plan.route).to be_a(Aethor::Generators::EndpointRoute)
  end
end
