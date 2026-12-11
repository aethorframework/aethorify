# frozen_string_literal: true

require "runtime_helper"

RSpec.describe Aethorify::OperationContext do
  subject(:context) { described_class.new(name: "Ana", "age" => 30) }

  describe "#initialize" do
    it "defines a reader for each key" do
      expect(context.name).to eq("Ana")
    end

    it "accepts string keys" do
      expect(context.age).to eq(30)
    end

    it "is empty without values" do
      expect(described_class.new.to_h).to eq({})
    end

    it "is frozen" do
      expect(context).to be_frozen
    end

    it "rejects a key named like a method of the context" do
      expect { described_class.new(keys: 1) }.to raise_error(ArgumentError, /keys is a method of OperationContext/)
    end
  end

  describe "#[]" do
    it "returns the value of a key" do
      expect(context[:name]).to eq("Ana")
    end

    it "raises KeyError for a missing key" do
      expect { context[:missing] }.to raise_error(KeyError)
    end
  end

  describe "#key?" do
    it "is true for a key of the context" do
      expect(context.key?(:name)).to be(true)
    end

    it "is false for any other key" do
      expect(context.key?(:missing)).to be(false)
    end
  end

  describe "#keys" do
    it "lists the keys as symbols" do
      expect(context.keys).to eq(%i[name age])
    end
  end

  describe "#to_h" do
    it "returns the values" do
      expect(context.to_h).to eq(name: "Ana", age: 30)
    end

    it "returns frozen values" do
      expect(context.to_h).to be_frozen
    end
  end

  describe "#merge" do
    it "returns a new context with the values added" do
      expect(context.merge(city: "Oaxaca").to_h).to eq(name: "Ana", age: 30, city: "Oaxaca")
    end

    it "replaces the value of an existing key" do
      expect(context.merge(name: "Luz").name).to eq("Luz")
    end

    it "leaves the original context as it was" do
      context.merge(city: "Oaxaca")
      expect(context.key?(:city)).to be(false)
    end
  end
end
