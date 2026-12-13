# frozen_string_literal: true

RSpec.describe Aethorify::Gemfile::Removal do
  describe ".apply" do
    let(:gemfile) do
      <<~RUBY
        source "https://rubygems.org"

        gem "rails", "~> 8.1"
        gem "rswag-api", "~> 2.17"

        group :development, :test do
          gem "rspec-rails", "~> 8.0"
          gem "rswag-specs", "~> 2.17", require: false
        end
      RUBY
    end

    it "removes the line of each gem, with its version and options" do
      body = described_class.apply(gemfile, %w[rswag-api rswag-specs])
      expect(body).not_to include("rswag")
    end

    it "keeps the other gems" do
      body = described_class.apply(gemfile, %w[rswag-api])
      expect(body).to include(%(gem "rails", "~> 8.1"), %(gem "rspec-rails", "~> 8.0"))
    end

    it "removes the group it leaves empty" do
      body = described_class.apply(gemfile, %w[rspec-rails rswag-specs])
      expect(body).to eq(%(source "https://rubygems.org"\n\ngem "rails", "~> 8.1"\ngem "rswag-api", "~> 2.17"\n))
    end

    it "does not remove a gem whose name only starts like it" do
      body = described_class.apply(gemfile, %w[rswag])
      expect(body).to eq(gemfile)
    end

    it "changes nothing without gems" do
      expect(described_class.apply(gemfile, [])).to eq(gemfile)
    end
  end
end
