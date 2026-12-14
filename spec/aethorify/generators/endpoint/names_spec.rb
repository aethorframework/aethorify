# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/names"

RSpec.describe Aethorify::Generators::Endpoint::Names do
  def names(class_name: "Order", api_version: "v1")
    described_class.new(
      class_name: class_name,
      singular_name: "order",
      plural_name: "orders",
      api_version: api_version,
    )
  end

  it "puts the controller in the module of the version" do
    expect(names.controller_class).to eq("V1::OrdersController")
  end

  it "follows the version asked for" do
    expect(names(api_version: "v2").controller_class).to eq("V2::OrdersController")
  end

  it "keeps the namespace of the resource inside the version" do
    expect(names(class_name: "Admin::Order").controller_class).to eq("V1::Admin::OrdersController")
  end

  it "does not put the version in the blueprint, shared by every version" do
    expect(names(api_version: "v2").blueprint_name).to eq("OrderBlueprint")
  end

  it "does not put the version in the operations, shared by every version" do
    expect(names(api_version: "v2").operation_name("index")).to eq("Orders::Index")
  end
end
