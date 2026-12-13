# frozen_string_literal: true

require "aethorify/gemfile/additions"

RSpec.describe Aethorify::Gemfile::Additions do
  describe ".apply" do
    subject(:result) { described_class.apply(body, by_group) }

    let(:body) do
      <<~GEMFILE
        source "https://rubygems.org"
        gem "rails"
        group :development, :test do
          gem "debug"
        end
      GEMFILE
    end

    let(:by_group) do
      {
        default: [["aethorify", 'gem "aethorify", "~> 0.2"']],
        development_test: [["rspec-rails", 'gem "rspec-rails", "~> 8.0"']],
        test: [["simplecov", 'gem "simplecov", "~> 1.3", require: false']],
      }
    end

    it "adds a default gem outside the groups" do
      expect(result).to include(%(gem "aethorify", "~> 0.2"\ngem "rails"))
    end

    it "adds to the group the Gemfile has, without a second block" do
      expect(result.scan("group :development, :test do").size).to eq(1)
    end

    it "adds the gems of a group the Gemfile lacks in a new block" do
      expect(result).to include(%(group :test do\n  gem "simplecov", "~> 1.3", require: false\nend))
    end

    it "leaves a gem the Gemfile already declares, whatever its version" do
      declared = body.sub('gem "rails"', %(gem "aethorify", "~> 0.1"\ngem "rails"))
      expect(described_class.apply(declared, by_group).scan('gem "aethorify"').size).to eq(1)
    end

    it "is idempotent" do
      expect(described_class.apply(result, by_group)).to eq(result)
    end
  end
end
