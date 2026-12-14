# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/layout"

RSpec.describe Aethorify::Generators::Endpoint::Layout do
  subject(:layout) do
    described_class.new(class_path: %w[admin], file_name: "order", plural_file_name: "orders", api_version: "v1")
  end

  let(:plain) do
    described_class.new(class_path: [], file_name: "order", plural_file_name: "orders", api_version: "v2")
  end

  it "puts the blueprint in its namespace, whatever the version" do
    expect(layout.blueprint).to eq("app/blueprints/admin/order_blueprint.rb")
  end

  it "names a contract after its action" do
    expect(layout.contract("create")).to eq("app/contracts/admin/create_order_contract.rb")
  end

  it "puts an operation in the folder of the resource" do
    expect(layout.operation("show")).to eq("app/operations/admin/orders/show.rb")
  end

  it "puts the spec of an operation next to its mirror" do
    expect(layout.operation_spec("show")).to eq("spec/operations/admin/orders/show_spec.rb")
  end

  it "writes the named schemas under spec/openapi" do
    expect(layout.openapi_schemas).to eq("spec/openapi/admin/orders.rb")
  end

  it "writes the request spec under the version" do
    expect(layout.request_spec).to eq("spec/requests/v1/admin/orders_spec.rb")
  end

  it "finds the controller under the version" do
    expect(layout.controller).to eq("app/controllers/v1/admin/orders_controller.rb")
  end

  it "routes the collection under its version and namespace" do
    expect(layout.route_path).to eq("/v1/admin/orders")
  end

  it "routes a resource without a namespace under its version" do
    expect(plain.route_path).to eq("/v2/orders")
  end

  it "lists the namespace blocks of the routes, the version first" do
    expect(layout.namespaces).to eq(%w[v1 admin])
  end
end
