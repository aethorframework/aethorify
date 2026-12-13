# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::ApiDocs::RswagRapidoc::RubocopPatch do
  describe ".apply" do
    let(:body) { "inherit_gem:\n  rubocop-shopify: rubocop.yml\n" }

    it "excludes the docs controller and the rswag request specs" do
      expect(described_class.apply(body))
        .to include("Rails/ApplicationController:", "RSpec/EmptyExampleGroup:", "- spec/requests/**/*")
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
