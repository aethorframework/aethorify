# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Quality::RspecRubocop::ImageProcessingPatch do
  describe ".apply" do
    let(:patched) { described_class.apply(rails_gemfile) }

    let(:rails_gemfile) do
      <<~GEMFILE
        # Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
        gem "image_processing", "~> 1.2"
        gem "bootsnap", require: false
      GEMFILE
    end

    it "moves image_processing to the 2.x series" do
      expect(patched).to include(%(gem "image_processing", "~> 2.0"\n))
    end

    it "declares ruby-vips without requiring it at boot" do
      expect(patched).to include(%(gem "ruby-vips", "~> 2.0", require: false\n))
    end

    it "keeps the comment Rails wrote and the lines around it" do
      expect(patched).to start_with("# Use Active Storage variants").and(end_with(%(gem "bootsnap", require: false\n)))
    end

    it "keeps the indentation of the line" do
      expect(described_class.apply(%(  gem "image_processing", "~> 1.2"\n)))
        .to include(%(  gem "ruby-vips", "~> 2.0", require: false\n))
    end

    it "is idempotent" do
      expect(described_class.apply(patched)).to eq(patched)
    end

    it "leaves a Gemfile that already declares ruby-vips" do
      body = %(gem "image_processing", "~> 1.2"\ngem "ruby-vips"\n)
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves a version the operator moved to another series" do
      body = %(gem "image_processing", "~> 2.3"\n)
      expect(described_class.apply(body)).to eq(body)
    end

    it "leaves a Gemfile without image_processing" do
      body = %(gem "rails"\n)
      expect(described_class.apply(body)).to eq(body)
    end
  end
end
