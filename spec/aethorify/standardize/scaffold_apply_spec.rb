# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::ScaffoldApply do
  include TmpRoot

  subject(:apply) { described_class.new(context) }

  let(:context) do
    Aethorify::Standardize::ApplyContext.new(
      root: root,
      mode: :apply,
      vars: { "app_alias" => "core", "workspace_name" => "acme" }
    )
  end

  describe "#report" do
    before do
      File.write(File.join(root, "Gemfile"), <<~GEMFILE)
        source "https://rubygems.org"
        gem "rails"
      GEMFILE
      FileUtils.mkdir_p(File.join(root, "config"))
      File.write(File.join(root, "config/routes.rb"), "Rails.application.routes.draw {}\n")
    end

    it "writes Dockerfile.dev with a plain bundle install" do
      apply.report
      expect(File.read(File.join(root, "Dockerfile.dev"))).to include("RUN bundle install")
    end

    it "writes Dockerfile.dev without a secret mount" do
      apply.report
      expect(File.read(File.join(root, "Dockerfile.dev"))).not_to include("--mount=type=secret")
    end

    it "takes test data from factories, not fixtures" do
      apply.report
      expect(File.read(File.join(root, "spec/rails_helper.rb"))).not_to include("fixture_paths")
    end

    it "writes a spec that lints every factory" do
      apply.report
      expect(File.read(File.join(root, "spec/factory_bot_spec.rb"))).to include("lint(traits: true")
    end

    it "leaves the files Rails generates to Rails" do
      apply.report
      %w[Dockerfile bin/docker-entrypoint .dockerignore config/database.yml].each do |name|
        expect(File).not_to exist(File.join(root, name))
      end
    end

    context "when Dockerfile.dev already exists" do
      let(:custom) do
        <<~DOCKER
          FROM docker.io/library/ruby:${RUBY_VERSION:?}-slim
          RUN bundle install
        DOCKER
      end

      before do
        File.write(File.join(root, "Dockerfile.dev"), custom)
      end

      it "leaves it untouched" do
        apply.report
        expect(File.read(File.join(root, "Dockerfile.dev"))).to eq(custom)
      end
    end
  end
end
