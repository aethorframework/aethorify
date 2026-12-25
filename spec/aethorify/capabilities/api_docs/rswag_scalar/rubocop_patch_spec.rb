# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagScalar::RubocopPatch do
  describe ".apply" do
    let(:body) { "inherit_gem:\n  rubocop-shopify: rubocop.yml\n" }

    it "excludes the rswag request specs" do
      expect(described_class.apply(body)).to include("RSpec/EmptyExampleGroup:", "- spec/requests/**/*")
    end

    it "excludes no controller, since the page is the engine's" do
      expect(described_class.apply(body)).not_to include("Rails/ApplicationController")
    end

    it "adds the staging environments" do
      expect(described_class.apply(body)).to include("Rails/UnknownEnv:", "- staging")
    end

    it "is idempotent" do
      once = described_class.apply(body)
      expect(described_class.apply(once)).to eq(once)
    end
  end
end
