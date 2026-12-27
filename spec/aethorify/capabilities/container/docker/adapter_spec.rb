# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Container::Docker::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:dockerfile_dev) { File.join(root, "Dockerfile.dev") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "cart", "workspace_name" => "acme" })
  end

  describe "#apply" do
    context "with the script that runs the suite in the Compose service" do
      let(:helpers) { File.join(root, "script/helpers") }
      let(:bin) { File.join(root, "bin") }

      before do
        adapter.apply
        File.write(File.join(helpers, "compose_app.sh"), <<~SH)
          compose_app_service() { echo cart; }
          compose_app_container_id() { echo abc123def456; }
          compose_app_test_database_url() { echo "postgres://db/cart_test"; }
        SH
        FileUtils.mkdir_p(bin)
        File.write(File.join(bin, "docker"), %(#!/usr/bin/env bash\necho "$@" >> "#{root}/docker_calls"\n))
        FileUtils.chmod(0o755, File.join(bin, "docker"))
      end

      it "forwards only its own arguments to rspec, not the container id" do
        env = { "PATH" => "#{bin}:#{ENV.fetch('PATH')}", "SKIP_DB_PREPARE" => "1" }
        system(env, "bash", File.join(helpers, "container_rspec.sh"), "--fail-fast", exception: true)
        expect(File.read(File.join(root, "docker_calls"))).to end_with("abc123def456 bundle exec rspec --fail-fast\n")
      end
    end

    it "writes Dockerfile.dev with a plain bundle install" do
      adapter.apply
      expect(File.read(dockerfile_dev)).to include("RUN bundle install")
    end

    it "writes Dockerfile.dev without a secret mount" do
      adapter.apply
      expect(File.read(dockerfile_dev)).not_to include("--mount=type=secret")
    end

    it "starts the image with bin/entrypoint.dev" do
      adapter.apply
      expect(File.read(dockerfile_dev)).to include('ENTRYPOINT ["/rails/bin/entrypoint.dev"]')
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

  describe "#standing_warnings" do
    let(:script) { File.join(root, "bin/docker-entrypoint.dev") }

    before do
      FileUtils.mkdir_p(File.join(root, "bin"))
      File.write(script, "#!/bin/bash -e\n")
    end

    context "when a Dockerfile.dev the app changed still starts the earlier script" do
      before do
        File.write(dockerfile_dev, "FROM ruby\nENTRYPOINT [\"/rails/bin/docker-entrypoint.dev\"]\n")
      end

      it "says it keeps the script and how to let it go" do
        expect(adapter.standing_warnings)
          .to include(start_with("Kept bin/docker-entrypoint.dev: Dockerfile.dev still starts it"))
      end
    end

    context "when Dockerfile.dev starts the script of this version" do
      before do
        File.write(dockerfile_dev, "FROM ruby\nENTRYPOINT [\"/rails/bin/entrypoint.dev\"]\n")
      end

      it "says nothing about it" do
        expect(adapter.standing_warnings).to be_empty
      end
    end
  end
end
