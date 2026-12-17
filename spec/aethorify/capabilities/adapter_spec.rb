# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Adapter do
  include TmpRoot

  subject(:adapter) { Aethorify::Capabilities::Container::Docker::Adapter.new(context) }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  describe "#label" do
    it "joins the capability and the adapter" do
      expect(adapter.label).to eq("container/docker")
    end
  end

  describe "#present?" do
    it "is false before the adapter applies" do
      expect(adapter.present?).to be(false)
    end

    it "is true after it applies" do
      adapter.apply
      expect(adapter.present?).to be(true)
    end

    it "is false while a file is one an earlier aethorify wrote" do
      adapter.apply
      earlier = Aethorify::Apply::FileHistory::ENTRIES.fetch("Dockerfile.dev").versions.first
      File.write(File.join(root, "Dockerfile.dev"), Aethorify::Apply::TemplateBody.render_erb(earlier, context.vars))
      expect(adapter.present?).to be(false)
    end

    it "is false while a file the gem owns differs from its template" do
      adapter.apply
      File.write(File.join(root, "script/helpers/compose_app.sh"), "#!/bin/sh\n# an older helper\n")
      expect(adapter.present?).to be(false)
    end

    it "is true while a file written once is one the app changed" do
      adapter.apply
      File.write(File.join(root, "docs/containers.md"), "# Our containers\n")
      expect(adapter.present?).to be(true)
    end
  end

  describe "#apply" do
    it "makes the helpers executable" do
      adapter.apply
      expect(File.executable?(File.join(root, "script/helpers/compose_app.sh"))).to be(true)
    end

    it "writes nothing on a dry run" do
      described_class
        .instance_method(:apply)
        .bind_call(Aethorify::Capabilities::Container::Docker::Adapter.new(context.with(mode: :dry_run)))
      expect(Dir.children(root)).to be_empty
    end
  end

  describe "#ready_error" do
    it "needs a Gemfile when the adapter adds gems" do
      quality = Aethorify::Capabilities::Quality::RspecRubocop::Adapter.new(context)
      expect(quality.ready_error).to eq(:missing_gemfile)
    end

    it "needs nothing when it adds none" do
      expect(adapter.ready_error).to be_nil
    end
  end

  describe "the Ruby templates of every adapter" do
    # RuboCop's default Layout/LineLength, which the .rubocop.yml `init` writes keeps. A longer line makes
    # `rubocop -a` rewrap the app's copy, and init then takes the file for one the app changed.
    let(:max) { 120 }

    let(:templates) do
      Aethorify::Capabilities::ADAPTERS
        .flat_map { |klass| klass::MANIFEST.files }
        .select { |file| file.path.end_with?(".rb", ".rake") }
        .map(&:template)
        .uniq
    end

    let(:long) do
      templates.flat_map do |path|
        File
          .readlines(path)
          .each_with_index
          .filter_map { |line, index| "#{path}:#{index + 1}" if line.chomp.size > max }
      end
    end

    it "fit the line length the app's RuboCop allows" do
      expect(long).to be_empty
    end
  end
end
