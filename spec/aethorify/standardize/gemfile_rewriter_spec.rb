# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::GemfileRewriter do
  describe ".apply" do
    let(:lockfile) { GemsFixture.default_lockfile }

    context "with pins of different segment counts" do
      let(:gemfile) do
        <<~GEMFILE
          source "https://rubygems.org"
          gem "rails", "~> 7.1"
          gem "puma", "6.4.0"
        GEMFILE
      end

      it "rewrites two-segment pins to two segments" do
        expect(described_class.apply(gemfile, lockfile)).to include('gem "rails", "~> 8.0"')
      end

      it "rewrites exact pins to ~> with three segments" do
        expect(described_class.apply(gemfile, lockfile)).to include('gem "puma", "~> 6.6.0"')
      end
    end

    context "with requirements other than ~>" do
      it "replaces a lower bound with the pin" do
        expect(described_class.apply(%(gem "puma", ">= 5.0"\n), lockfile)).to eq(%(gem "puma", "~> 6.6"\n))
      end

      it "replaces every requirement of the line, keeping its options" do
        expect(described_class.apply(%(gem "rails", "~> 7.1", ">= 7.1.3", require: false\n), lockfile))
          .to eq(%(gem "rails", "~> 8.0", require: false\n))
      end
    end

    context "with outdated overrides" do
      let(:gemfile) { %(gem "auth0", "~> 5.18"\n) }

      let(:lockfile) do
        <<~LOCK
          GEM
            remote: https://rubygems.org/
            specs:
              auth0 (5.20.0)

          PLATFORMS
            ruby

          DEPENDENCIES
            auth0
        LOCK
      end

      it "prefers override versions over the lockfile" do
        result = described_class.apply(gemfile, lockfile, overrides: { "auth0" => "6.1.0" })
        expect(result).to eq(%(gem "auth0", "~> 6.1"\n))
      end
    end

    context "when the pin already matches" do
      let(:gemfile) { %(gem "rails", "~> 8.0"\n) }

      it "leaves the line unchanged" do
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when the gem uses a hash-rocket git source" do
      let(:gemfile) { %(gem "rails", :git => "https://example.com/rails.git"\n) }

      it "leaves the line unchanged" do
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when the gem uses a keyword git source" do
      let(:gemfile) { %(gem "rails", git: "https://example.com/rails.git"\n) }

      it "leaves the line unchanged" do
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when the gem is absent from the lockfile" do
      let(:gemfile) { %(gem "unknown", "~> 1.0"\n) }

      it "leaves the line unchanged" do
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when a gem is indented inside a source block" do
      let(:lockfile) do
        <<~LOCK
          GEM
            remote: https://rubygems.pkg.github.com/acme/
            specs:
              aethorify (0.1.0)

          PLATFORMS
            ruby

          DEPENDENCIES
            aethorify (~> 0.1.0)!
        LOCK
      end

      let(:gemfile) do
        <<~GEMFILE
          source "https://rubygems.pkg.github.com/acme" do
            gem "aethorify", "~> 0.1.0"
          end
        GEMFILE
      end

      it "preserves leading whitespace" do
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when the Gemfile pin has three segments" do
      let(:lockfile) do
        <<~LOCK
          GEM
            remote: https://rubygems.org/
            specs:
              aethorify (0.1.0)

          PLATFORMS
            ruby

          DEPENDENCIES
            aethorify
        LOCK
      end

      it "rewrites to ~> x.y.z" do
        gemfile = %(gem "aethorify", "~> 0.0.9"\n)
        expect(described_class.apply(gemfile, lockfile)).to eq(%(gem "aethorify", "~> 0.1.0"\n))
      end

      it "leaves an already-matching pin unchanged" do
        gemfile = %(  gem "aethorify", "~> 0.1.0"\n)
        expect(described_class.apply(gemfile, lockfile)).to eq(gemfile)
      end
    end

    context "when the Gemfile pin has two segments" do
      let(:lockfile) do
        <<~LOCK
          GEM
            remote: https://rubygems.org/
            specs:
              foo (1.2.3)

          PLATFORMS
            ruby

          DEPENDENCIES
            foo
        LOCK
      end

      it "rewrites to ~> x.y" do
        gemfile = %(gem "foo", "~> 1.0"\n)
        expect(described_class.apply(gemfile, lockfile)).to eq(%(gem "foo", "~> 1.2"\n))
      end
    end
  end
end
