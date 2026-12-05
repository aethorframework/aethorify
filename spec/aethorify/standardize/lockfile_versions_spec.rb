# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::LockfileVersions do
  describe ".parse" do
    let(:body) do
      <<~LOCKFILE
        GEM
          remote: https://rubygems.org/
          specs:
            puma (6.6.0)
            rails (8.0.2)
              actionpack (= 8.0.2)

        PLATFORMS
          ruby

        DEPENDENCIES
          rails

        BUNDLED WITH
           2.5.22
      LOCKFILE
    end

    it "collects resolved versions from GEM specs" do
      expect(described_class.parse(body)).to eq("puma" => "6.6.0", "rails" => "8.0.2")
    end

    it "ignores nested dependency lines without own versions" do
      expect(described_class.parse(body)).not_to have_key("actionpack")
    end
  end

  describe ".normalize_version" do
    it "keeps the leading semver token" do
      expect(described_class.normalize_version("8.0.2 x86_64-linux")).to eq("8.0.2")
    end

    context "when the token is not semver" do
      it "returns nil" do
        expect(described_class.normalize_version("java")).to be_nil
      end
    end
  end
end
