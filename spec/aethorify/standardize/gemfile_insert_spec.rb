# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::GemfileInsert do
  describe ".into_group" do
    subject(:result) { described_class.into_group(body, %i[development test], gems) }

    let(:gems) { [["rspec-rails", 'gem "rspec-rails", "~> 8.0"']] }

    let(:body) do
      <<~GEMFILE
        source "https://rubygems.org"
        gem "rails"
        group :development, :test do
          gem "debug"
        end
      GEMFILE
    end

    it "merges into the existing matching group" do
      expect(result.scan("group :development, :test do").size).to eq(1)
    end

    it "inserts the gem line" do
      expect(result).to include('gem "rspec-rails", "~> 8.0"')
    end
  end
end
