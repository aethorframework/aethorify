# frozen_string_literal: true

RSpec.describe Aethorify::Init do
  include TmpRoot

  let(:app_root) { File.join(root, "acme", "demo") }
  let(:io) { StringIO.new }

  def run_init(options = CommandOptionsHelper.command_options, out: io)
    described_class.new(root: app_root, options: options, io: out).call
  end

  def app_file(*path)
    File.join(app_root, *path)
  end

  before do
    FileUtils.mkdir_p(app_root)
    InitFixture.write_minimal_rails(app_root)
  end

  describe "#call" do
    context "with dry-run on a minimal Rails app" do
      before do
        run_init(CommandOptionsHelper.command_options(mode: :dry_run, verbosity: :verbose))
      end

      it "plans scaffold and related domains" do
        expect(io.string).to include("run    Standardizing scaffold", "Dry-run complete for demo")
      end

      it "writes nothing" do
        expect(File).not_to exist(app_file("Dockerfile.dev"))
      end
    end

    context "when not verbose" do
      before do
        run_init
      end

      it "hides the domain progress" do
        expect(io.string).not_to include("Standardizing")
      end

      it "reports completion" do
        expect(io.string).to include("ok     Init complete for demo")
      end
    end

    context "when installing the generators" do
      before do
        run_init
      end

      it "installs the aethor:endpoint generator" do
        expect(File.read(app_file("lib/generators/aethor/endpoint/endpoint_generator.rb")))
          .to include("class EndpointGenerator < Rails::Generators::NamedBase")
      end

      it "installs the blueprint template" do
        expect(File).to exist(app_file("lib/generators/aethor/endpoint/templates/blueprint.rb.tt"))
      end

      %w[endpoint/templates/contract.rb.tt endpoint/request_spec_writer.rb page/page_generator.rb].each do |path|
        it "installs #{path}" do
          expect(File).to exist(app_file("lib/generators/aethor", path))
        end
      end

      it "adds the blueprinter and dry-validation gems" do
        expect(File.read(app_file("Gemfile"))).to include('gem "blueprinter"', 'gem "dry-validation"')
      end
    end

    context "when applying scaffold" do
      before do
        run_init(out: StringIO.new)
      end

      it "creates Dockerfile.dev" do
        expect(File).to exist(app_file("Dockerfile.dev"))
      end

      it "installs dependencies in Dockerfile.dev" do
        expect(File.read(app_file("Dockerfile.dev"))).to include("bundle install")
      end

      it "creates mise.toml" do
        expect(File).to exist(app_file("mise.toml"))
      end

      it "skips scaffold on a second run" do
        run_init(CommandOptionsHelper.command_options(verbosity: :verbose))
        expect(io.string).to include("skip   Skipping scaffold")
      end
    end

    context "when force is true" do
      before do
        run_init(out: StringIO.new)
        run_init(CommandOptionsHelper.command_options(mode: :dry_run, scope: :force, verbosity: :verbose))
      end

      it "re-runs all domains" do
        expect(io.string).to include(
          "run    Standardizing scaffold (force)",
          "run    Standardizing hooks (force)",
          "Dry-run complete (force) for demo"
        )
      end

      it "does not skip scaffold" do
        expect(io.string).not_to include("Skipping scaffold")
      end
    end
  end
end
