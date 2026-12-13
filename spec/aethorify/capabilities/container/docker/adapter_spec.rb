# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Container::Docker::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:dockerfile_dev) { File.join(root, "Dockerfile.dev") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  describe "#apply" do
    it "writes Dockerfile.dev with a plain bundle install" do
      adapter.apply
      expect(File.read(dockerfile_dev)).to include("RUN bundle install")
    end

    it "writes Dockerfile.dev without a secret mount" do
      adapter.apply
      expect(File.read(dockerfile_dev)).not_to include("--mount=type=secret")
    end

    it "leaves the files Rails generates to Rails" do
      adapter.apply
      %w[Dockerfile bin/docker-entrypoint .dockerignore config/database.yml].each do |name|
        expect(File).not_to exist(File.join(root, name))
      end
    end

    it "leaves a Dockerfile.dev the app changed" do
      custom = "FROM docker.io/library/ruby:${RUBY_VERSION:?}-slim\nRUN bundle install\n"
      File.write(dockerfile_dev, custom)
      adapter.apply
      expect(File.read(dockerfile_dev)).to eq(custom)
    end
  end
end
