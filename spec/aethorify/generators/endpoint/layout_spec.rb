# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/layout"

RSpec.describe Aethorify::Generators::Endpoint::Layout do
  subject(:layout) { described_class.new(class_path: %w[admin], file_name: "order", plural_file_name: "orders") }

  it "puts the blueprint in its namespace" do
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

  it "writes the request spec under spec/requests" do
    expect(layout.request_spec).to eq("spec/requests/admin/orders_spec.rb")
  end

  it "finds the controller" do
    expect(layout.controller).to eq("app/controllers/admin/orders_controller.rb")
  end

  it "routes the collection under its namespace" do
    expect(layout.route_path).to eq("/admin/orders")
  end

  it "has a route without a namespace" do
    expect(described_class.new(class_path: [], file_name: "order", plural_file_name: "orders").route_path)
      .to eq("/orders")
  end
end
