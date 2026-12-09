# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::ContextGems do
  describe ".apply" do
    let(:body) { %(source "https://rubygems.org"\ngem "rails"\n) }

    it "adds dry-operation" do
      expect(described_class.apply(body)).to include(%(gem "dry-operation", "~> 1.0"\n))
    end

    it "does not add waterfall" do
      expect(described_class.apply(body)).not_to include("waterfall")
    end

    it "only adds what is missing" do
      with_gem = %(#{body}gem "dry-operation", "~> 1.2"\n)
      expect(described_class.apply(with_gem).scan("dry-operation").size).to eq(1)
    end

    it "is idempotent" do
      once = described_class.apply(body)
      expect(described_class.apply(once)).to eq(once)
    end
  end
end
