# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::RubyPin::Dockerfile do
  describe ".apply" do
    let(:aligned) do
      "ARG RUBY_VERSION\nFROM docker.io/library/ruby:${RUBY_VERSION:-slim}${RUBY_VERSION:+-slim} AS base\n"
    end

    it "aligns the Dockerfile Rails writes" do
      body = "ARG RUBY_VERSION=4.0.10\nFROM docker.io/library/ruby:$RUBY_VERSION-slim AS base\n"
      expect(described_class.apply(body)).to eq(aligned)
    end

    it "replaces the ${RUBY_VERSION:?} form, which Docker does not document" do
      body = "ARG RUBY_VERSION\nFROM docker.io/library/ruby:${RUBY_VERSION:?}-slim AS base\n"
      expect(described_class.apply(body)).to eq(aligned)
    end

    it "replaces a version default" do
      body = "ARG RUBY_VERSION\nFROM ruby:${RUBY_VERSION:-3.3}-slim AS base\n"
      expect(described_class.apply(body)).to eq(aligned.sub("docker.io/library/", ""))
    end

    it "replaces a hardcoded version" do
      expect(described_class.apply("FROM ruby:3.3.6-slim AS base\n")).to eq(aligned)
    end

    it "keeps the variant of the image" do
      body = "ARG RUBY_VERSION\nFROM ruby:$RUBY_VERSION-alpine\n"
      expect(described_class.apply(body)).to include("FROM ruby:${RUBY_VERSION:-alpine}${RUBY_VERSION:+-alpine}\n")
    end

    it "falls back to the latest image when there is no variant" do
      body = "ARG RUBY_VERSION\nFROM ruby:${RUBY_VERSION}\n"
      expect(described_class.apply(body)).to include("FROM ruby:${RUBY_VERSION:-latest}\n")
    end

    it "is idempotent" do
      expect(described_class.apply(aligned)).to eq(aligned)
    end
  end
end
