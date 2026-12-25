# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagScalar::PageRoutesPatch do
  include RoutesBody

  describe ".apply" do
    let(:page) { [%(mount Rswag::Api::Engine => "/api-docs"), %(root "docs#index")] }

    it "mounts rswag-api and keeps the earlier page at the root" do
      expect(described_class.apply(draw)).to eq(draw(*page))
    end

    it "places them under the scaffold's root comment, in place of its example" do
      body = draw(%(# Defines the root path route ("/")), %(# root "posts#index"))
      expect(described_class.apply(body)).to eq(draw(%(# Defines the root path route ("/")), *page))
    end

    it "leaves the routes that have both" do
      expect(described_class.apply(draw(*page))).to eq(draw(*page))
    end

    it "mounts no engine" do
      expect(described_class.apply(draw)).not_to include("AethorDocs")
    end
  end
end
