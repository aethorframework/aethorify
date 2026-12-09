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

  def attempt_init
    run_init
  rescue described_class::Error
    nil
  end

  before do
    FileUtils.mkdir_p(app_root)
    InitFixture.write_minimal_rails(app_root)
  end

  describe "#call" do
    context "with tools to install the gems" do
      let(:gems) { instance_double(Aethorify::GemSetup, call: nil) }
      let(:tools) { instance_double(Aethorify::ToolRunner) }

      before do
        allow(Aethorify::GemSetup).to receive(:new).and_return(gems)
      end

      it "installs and pins the gems it added" do
        described_class.new(root: app_root, io: io, tools: tools).call
        expect(gems).to have_received(:call)
      end

      it "installs nothing on a dry run" do
        options = CommandOptionsHelper.command_options(mode: :dry_run)
        described_class.new(root: app_root, options: options, io: io, tools: tools).call
        expect(Aethorify::GemSetup).not_to have_received(:new)
      end
    end

    it "leaves the gems to the caller without tools" do
      allow(Aethorify::GemSetup).to receive(:new)
      run_init
      expect(Aethorify::GemSetup).not_to have_received(:new)
    end

    context "when the app runs an unsupported Rails" do
      before do
        File.write(app_file("Gemfile.lock"), "GEM\n  specs:\n    railties (9.0.0)\n\n")
      end

      it "stops and names the supported versions" do
        expect { run_init }.to raise_error(described_class::Error, /Rails 9\.0\.0 is not supported.*Rails ~> 8\.0/)
      end

      it "writes nothing" do
        files = Dir.children(app_root).sort
        attempt_init
        expect(Dir.children(app_root).sort).to eq(files)
      end
    end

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

    context "when the app has the bases Rails generates" do
      before do
        FileUtils.mkdir_p(app_file("app/jobs"))
        File.write(app_file("app/jobs/application_job.rb"), "class ApplicationJob < ActiveJob::Base\nend\n")
        File.write(
          app_file("config/application.rb"),
          "module Demo\n  class Application < Rails::Application\n  end\nend\n",
        )
        run_init
      end

      it "describes ApplicationJob" do
        expect(File.read(app_file("app/jobs/application_job.rb"))).to start_with("# Base of every background job.\n")
      end

      it "describes the Application class" do
        expect(File.read(app_file("config/application.rb"))).to include("  # The Rails application")
      end
    end

    context "when installing the specs of the bases with logic" do
      before do
        run_init
      end

      %w[controllers/concerns/json_api operations/application_organizer operations/operation_context].each do |path|
        it "installs spec/#{path}_spec.rb" do
          expect(File).to exist(app_file("spec", "#{path}_spec.rb"))
        end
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
          "Dry-run complete (force) for demo",
        )
      end

      it "does not skip scaffold" do
        expect(io.string).not_to include("Skipping scaffold")
      end
    end
  end
end
