# frozen_string_literal: true

require "runtime_helper"

RSpec.describe Aethorify::Blueprint do
  let(:record) { OrderItem.new(id: 7, name: "Lamp", total: 10) }

  let(:record_class) do
    Class.new do
      include ActiveModel::Model

      attr_accessor :id, :name, :total
    end
  end

  let(:blueprint) do
    Class.new(described_class) do
      identifier :id
      fields :name, :total
    end
  end

  before do
    stub_const("OrderItem", record_class)
  end

  describe ".render_as_hash" do
    subject(:resource) { blueprint.render_as_hash(record) }

    it "renders the identifier as a string id" do
      expect(resource[:id]).to eq("7")
    end

    it "renders the JSON:API type from the model name" do
      expect(resource[:type]).to eq("order-items")
    end

    it "renders every other field under attributes" do
      expect(resource[:attributes]).to eq(name: "Lamp", total: 10)
    end
  end

  describe ".render" do
    it "wraps the resource object in a document with root data" do
      expect(JSON.parse(blueprint.render(record, root: :data)).dig("data", "id")).to eq("7")
    end

    it "renders a collection as an array of resource objects" do
      expect(blueprint.render_as_hash([record, record]).pluck(:type)).to eq(%w[order-items order-items])
    end
  end
end
