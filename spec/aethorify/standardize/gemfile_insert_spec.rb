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

  describe ".into_default" do
    subject(:result) { described_class.into_default(body, gems) }

    let(:gems) do
      [
        ["blueprinter", 'gem "blueprinter", "~> 1.0"'],
        ["dry-operation", 'gem "dry-operation", "~> 1.0"'],
        ["dry-validation", 'gem "dry-validation", "~> 1.0"'],
      ]
    end

    let(:body) do
      <<~GEMFILE
        source "https://rubygems.org"

        gem "bootsnap", require: false
        gem "diplomat"
        source "https://rubygems.pkg.github.com/acme" do
          gem "internal-rails"
        end
        gem "ostruct"
        gem "rails"
      GEMFILE
    end

    let(:expected) do
      <<~GEMFILE
        source "https://rubygems.org"

        gem "blueprinter", "~> 1.0"
        gem "bootsnap", require: false
        gem "diplomat"
        gem "dry-operation", "~> 1.0"
        gem "dry-validation", "~> 1.0"
        source "https://rubygems.pkg.github.com/acme" do
          gem "internal-rails"
        end
        gem "ostruct"
        gem "rails"
      GEMFILE
    end

    it "sorts the new gems among the direct entries, never inside a source block" do
      expect(result).to eq(expected)
    end

    context "when the block sorts after the new gem" do
      let(:gems) { [["zeitwerk-extra", 'gem "zeitwerk-extra"'], ["aaa", 'gem "aaa"']] }

      it "puts a gem that sorts before the block's first gem in front of the block" do
        expect(result.lines.map(&:strip)).to start_with('source "https://rubygems.org"', "", 'gem "aaa"')
      end

      it "puts a gem that sorts after everything at the end of the section" do
        expect(result.lines.last).to eq(%(gem "zeitwerk-extra"\n))
      end
    end
  end
end
