# frozen_string_literal: true

require_relative "../../../../lib/aethorify/generators/endpoint/route"

RSpec.describe Aethorify::Generators::Endpoint::Route do
  subject(:route) { described_class.new("orders", %w[show index], %w[v1]) }

  let(:routes) do
    <<~RUBY
      Rails.application.routes.draw do
        namespace :v2 do
          resources :orders, only: %i[index]
        end
        namespace :v1 do
          resources :users, only: %i[index]
        end
      end
    RUBY
  end

  describe "#added" do
    it "routes the actions in the order Rails lists them" do
      expect(route.added("")).to eq("resources :orders, only: %i[index show]")
    end

    it "adds nothing when the version routes the resource" do
      expect(route.added("  namespace :v1 do\n    resources :orders\n  end\n")).to be_nil
    end

    it "adds a line when only another version routes it" do
      expect(route.added(routes)).to include("resources :orders,")
    end

    it "adds a line when the version has no block yet" do
      expect(route.added("Rails.application.routes.draw do\nend\n")).to include("resources :orders,")
    end

    it "adds nothing without actions" do
      expect(described_class.new("orders", [], %w[v1]).added("")).to be_nil
    end

    it "does not take a resource whose name starts the same" do
      expect(route.added("  namespace :v1 do\n    resources :orders_items\n  end\n")).to include("resources :orders,")
    end

    it "finds a resource in a block inside another block" do
      nested = described_class.new("orders", %w[index], %w[v1 admin])
      source = "  namespace :v1 do\n    namespace :admin do\n      resources :orders\n    end\n  end\n"
      expect(nested.added(source)).to be_nil
    end
  end

  describe "#extension" do
    def block(line, version = "v1")
      "Rails.application.routes.draw do\n  namespace :#{version} do\n    #{line}\n  end\nend\n"
    end

    it "adds the actions to the symbols of an only list" do
      expect(route.extension(block("resources :orders, only: %i[create]")))
        .to eq(block("resources :orders, only: %i[index show create]"))
    end

    it "adds the actions to a plain array" do
      expect(route.extension(block("resources :orders, only: [:index]")))
        .to eq(block("resources :orders, only: %i[index show]"))
    end

    it "extends the line of its version and leaves the other version's" do
      source = "namespace :v2 do\n  resources :orders, only: %i[index]\nend\n#{block("resources :orders, only: %i[show]")}"
      expect(route.extension(source)).to eq(
        "namespace :v2 do\n  resources :orders, only: %i[index]\nend\n#{block("resources :orders, only: %i[index show]")}"
      )
    end

    it "changes nothing when the actions are listed" do
      expect(route.extension(block("resources :orders, only: %i[index show]"))).to be_nil
    end

    it "changes nothing when all actions are routed" do
      expect(route.extension(block("resources :orders"))).to be_nil
    end

    it "changes nothing when the resource is not routed" do
      expect(route.extension(block("resources :users, only: %i[index]"))).to be_nil
    end

    it "changes nothing when only another version routes it" do
      expect(route.extension(routes)).to be_nil
    end
  end
end
