# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::GemfilePins do
  subject(:pins) do
    described_class.new(
      "rubocop" => "~> 1.0",
      "reek" => "~> 6.0",
      "simplecov" => "~> 1.0",
      "local" => nil,
      "vcr" => nil,
    )
  end

  let(:lockfile) do
    <<~LOCK
      GEM
        remote: https://rubygems.org/
        specs:
          local (0.1.0)
          reek (6.6.0)
          rubocop (1.93.2)
          simplecov (1.3.2)
          vcr (6.4.0)

      DEPENDENCIES
        rubocop
    LOCK
  end

  describe "#apply" do
    it "replaces the major range of the catalog with the minor Bundler resolved" do
      expect(pins.apply(%(  gem "rubocop", "~> 1.0"\n), lockfile)).to eq(%(  gem "rubocop", "~> 1.93"\n))
    end

    it "pins a gem the catalog leaves without a version" do
      expect(pins.apply(%(gem "vcr"\n), lockfile)).to eq(%(gem "vcr", "~> 6.4"\n))
    end

    it "keeps the options of the line" do
      expect(pins.apply(%(gem "simplecov", "~> 1.0", require: false\n), lockfile))
        .to eq(%(gem "simplecov", "~> 1.3", require: false\n))
    end

    it "leaves a version the operator chose" do
      body = %(gem "reek", "~> 6.5"\n)
      expect(pins.apply(body, lockfile)).to eq(body)
    end

    it "leaves a gem that is not in the catalog" do
      body = %(gem "bootsnap", require: false\n)
      expect(pins.apply(body, lockfile)).to eq(body)
    end

    it "leaves a gem with a path source" do
      body = %(gem "local", path: "../local"\n)
      expect(pins.apply(body, lockfile)).to eq(body)
    end

    it "leaves a gem the lockfile does not resolve" do
      body = %(gem "webmock"\n)
      expect(described_class.new("webmock" => nil).apply(body, lockfile)).to eq(body)
    end

    it "is idempotent" do
      once = pins.apply(%(gem "rubocop", "~> 1.0"\n), lockfile)
      expect(pins.apply(once, lockfile)).to eq(once)
    end
  end

  describe "#rewrite" do
    include TmpRoot

    let(:gemfile) { File.join(root, "Gemfile") }

    it "writes the pins and reports the change" do
      File.write(gemfile, %(gem "vcr"\n))
      expect([pins.rewrite(gemfile, lockfile), File.read(gemfile)]).to eq([true, %(gem "vcr", "~> 6.4"\n)])
    end

    it "reports no change when nothing needs a pin" do
      File.write(gemfile, %(gem "vcr", "~> 6.4"\n))
      expect(pins.rewrite(gemfile, lockfile)).to be(false)
    end
  end
end
