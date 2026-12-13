# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Api::JsonApi::ApplicationControllerPatch do
  describe ".apply" do
    let(:bare) { "class ApplicationController < ActionController::API\nend\n" }
    let(:legacy) { "class ApplicationController < ActionController::API\n  include JsonApi\nend\n" }
    let(:included) { "class ApplicationController < ActionController::API\n  include Aethorify::JsonApi\nend\n" }

    it "includes Aethorify::JsonApi right after the class line" do
      expect(described_class.apply(bare)).to eq(included)
    end

    it "leaves a controller that already includes it" do
      expect(described_class.apply(included)).to eq(included)
    end

    it "points the include of a removed JsonApi copy at the gem's concern" do
      expect(described_class.apply(legacy)).to eq(included)
    end

    it "keeps including the app's own JsonApi concern" do
      expect(described_class.keep_own_concern(legacy)).to eq(legacy)
    end

    it "leaves any other file as it is" do
      expect(described_class.apply("class Other\nend\n")).to eq("class Other\nend\n")
    end
  end
end
