# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/route"

RSpec.describe Aethorify::Generators::Endpoint::Route do
  subject(:route) { described_class.new("orders", %w[show index]) }

  describe "#added" do
    it "routes the actions in the order Rails lists them" do
      expect(route.added("")).to eq("resources :orders, only: %i[index show]")
    end

    it "adds nothing when the resource is routed" do
      expect(route.added("  resources :orders\n")).to be_nil
    end

    it "adds nothing without actions" do
      expect(described_class.new("orders", []).added("")).to be_nil
    end

    it "does not take a resource whose name starts the same" do
      expect(route.added("  resources :orders_items\n")).to include("resources :orders,")
    end
  end

  describe "#extension" do
    it "adds the actions to the symbols of an only list" do
      expect(route.extension("  resources :orders, only: %i[create]\n"))
        .to eq(["  resources :orders, only: %i[create]", "  resources :orders, only: %i[index show create]"])
    end

    it "adds the actions to a plain array" do
      expect(route.extension("resources :orders, only: [:index]\n").last)
        .to eq("resources :orders, only: %i[index show]")
    end

    it "changes nothing when the actions are listed" do
      expect(route.extension("resources :orders, only: %i[index show]\n")).to be_nil
    end

    it "changes nothing when all actions are routed" do
      expect(route.extension("resources :orders\n")).to be_nil
    end

    it "changes nothing when the resource is not routed" do
      expect(route.extension("resources :users, only: %i[index]\n")).to be_nil
    end
  end
end
