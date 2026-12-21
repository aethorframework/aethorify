# frozen_string_literal: true

require_relative "../../dev/upstream_templates"

RSpec.describe Dev::UpstreamTemplates do
  subject(:templates) { described_class.new(releases:, recorded:) }

  let(:recorded) { {} }
  let(:upstream) { { "gem" => "rspec-rails", "template" => "templates/rails_helper.rb", "since" => "6.0" } }
  let(:releases) { instance_double(described_class::Releases) }

  let(:bodies) do
    {
      "5.1.0" => "require 'old'\n",
      "6.0.0" => "require 'rspec/rails'\n",
      "6.1.0" => "# Reworded\nrequire \"rspec/rails\"\n",
      "7.0.0" => "require 'rspec/rails'\nrequire 'webmock'\n",
    }
  end

  before do
    allow(releases)
      .to receive(:versions)
      .with("rspec-rails")
      .and_return(bodies.keys.map { |key| Gem::Version.new(key) })
    allow(releases).to receive(:read) { |_gem, version, _template| bodies.fetch(version.to_s) }
  end

  describe "#record" do
    it "records the source and one file of each code its releases since `since` wrote" do
      expect(templates.record("spec/rails_helper.rb", upstream)).to eq(
        upstream.merge("versions" => ["require 'rspec/rails'\n", "require 'rspec/rails'\nrequire 'webmock'\n"]),
      )
    end

    context "when file_history.yml recorded the same source" do
      let(:recorded) { { "spec/rails_helper.rb" => { "upstream" => upstream.merge("versions" => ["kept\n"]) } } }

      it "keeps what it recorded, without asking RubyGems" do
        expect(templates.record("spec/rails_helper.rb", upstream)).to eq(upstream.merge("versions" => ["kept\n"]))
      end
    end

    context "when file_history.yml recorded another source" do
      let(:recorded) do
        { "spec/rails_helper.rb" => { "upstream" => upstream.merge("since" => "7.0", "versions" => ["kept\n"]) } }
      end

      it "fetches the versions again" do
        expect(templates.record("spec/rails_helper.rb", upstream)["versions"].size).to eq(2)
      end
    end

    it "fails when it has to fetch them and RubyGems does not answer" do
      allow(releases).to receive(:versions).and_return(nil)
      expect { templates.record("spec/rails_helper.rb", upstream) }.to raise_error(/did not list rspec-rails/)
    end
  end

  describe ".variants" do
    let(:template) do
      <<~ERB
        require "rspec/rails"
        <% if RSpec::Rails::FeatureCheck.has_active_record? -%>
        ActiveRecord::Migration.maintain_test_schema!
        <% else -%>
        # No database
        <% end -%>
      ERB
    end

    it "renders a template for each value of its conditions" do
      expect(described_class.variants(template)).to contain_exactly(
        %(require "rspec/rails"\nActiveRecord::Migration.maintain_test_schema!\n),
        %(require "rspec/rails"\n# No database\n),
      )
    end

    it "keeps a file that is not a template as it is" do
      expect(described_class.variants("require 'x'\n")).to eq(["require 'x'\n"])
    end
  end

  describe ".releases" do
    let(:listed) do
      [
        { "number" => "8.0.0", "prerelease" => false },
        { "number" => "8.1.0.rc1", "prerelease" => true },
        { "number" => "7.1.0", "prerelease" => false },
      ]
    end

    it "leaves the prereleases out, oldest first" do
      expect(described_class::Releases.releases(listed))
        .to eq([Gem::Version.new("7.1.0"), Gem::Version.new("8.0.0")])
    end
  end
end
