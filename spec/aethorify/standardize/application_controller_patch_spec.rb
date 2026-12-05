# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::ApplicationControllerPatch do
  describe ".apply" do
    it "includes JsonApi right after the class line" do
      body = "class ApplicationController < ActionController::API\nend\n"
      expect(described_class.apply(body))
        .to eq("class ApplicationController < ActionController::API\n  include JsonApi\nend\n")
    end

    it "leaves a controller that already includes it" do
      body = "class ApplicationController < ActionController::API\n  include JsonApi\nend\n"
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves any other file as it is" do
      expect(described_class.apply("class Other\nend\n")).to eq("class Other\nend\n")
    end
  end
end
