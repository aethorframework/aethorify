# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::ScaffoldGems do
  describe ".apply" do
    subject(:result) { described_class.apply(body) }

    let(:body) do
      <<~GEMFILE
        source "https://rubygems.org"
        gem "rails"
        group :development, :test do
          gem "debug"
        end
      GEMFILE
    end

    it "does not add a duplicate group block" do
      expect(result.scan("group :development, :test do").size).to eq(1)
    end

    it "inserts rspec-rails" do
      expect(result).to include('gem "rspec-rails"')
    end

    it "inserts factory_bot_rails" do
      expect(result).to include('gem "factory_bot_rails"')
    end
  end
end
