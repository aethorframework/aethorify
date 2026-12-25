# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagScalar::RoutesPatch do
  include RoutesBody

  def mounted(at = "/")
    [%(mount Rswag::Api::Engine => "/api-docs"), %(mount AethorDocs::Engine => "#{at}")]
  end

  describe ".apply" do
    it "mounts rswag-api and the engine at the root, last" do
      expect(described_class.apply(draw(%(get "up" => "rails/health#show"))))
        .to eq(draw(%(get "up" => "rails/health#show"), *mounted))
    end

    it "mounts the engine at /docs when the app has its own root" do
      expect(described_class.apply(draw(%(root "home#index")))).to eq(draw(%(root "home#index"), *mounted("/docs")))
    end

    it "takes the root of the earlier page for the engine" do
      expect(described_class.apply(draw(mounted.first, %(root "docs#index")))).to eq(draw(*mounted))
    end

    it "leaves an engine the app mounted elsewhere" do
      body = draw(*mounted("/reference"))
      expect(described_class.apply(body)).to eq(body)
    end

    it "is idempotent" do
      once = described_class.apply(draw)
      expect(described_class.apply(once)).to eq(once)
    end

    it "leaves a file that draws no routes" do
      expect(described_class.apply("# none\n")).to eq("# none\n")
    end
  end

  describe ".root_occupied?" do
    it "is true for a root of the app's own" do
      expect(described_class.root_occupied?(%(  root "home#index"\n))).to be(true)
    end

    it "is false for the root of the earlier page" do
      expect(described_class.root_occupied?(%(  root "docs#index"\n))).to be(false)
    end
  end
end
