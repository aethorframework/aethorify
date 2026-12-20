# frozen_string_literal: true

RSpec.describe Aethorify::CLI::Commands::Init do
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
      let(:gems) { instance_double(Aethorify::CLI::GemSetup, call: nil) }
      let(:tools) { instance_double(Aethorify::CLI::ToolRunner) }

      before do
        allow(Aethorify::CLI::GemSetup).to receive(:new).and_return(gems)
      end

      it "installs and pins the gems it added" do
        described_class.new(root: app_root, io: io, tools: tools).call
        expect(gems).to have_received(:call)
      end

      it "installs nothing on a dry run" do
        options = CommandOptionsHelper.command_options(mode: :dry_run)
        described_class.new(root: app_root, options: options, io: io, tools: tools).call
        expect(Aethorify::CLI::GemSetup).not_to have_received(:new)
      end
    end

    it "leaves the gems to the caller without tools" do
      allow(Aethorify::CLI::GemSetup).to receive(:new)
      run_init
      expect(Aethorify::CLI::GemSetup).not_to have_received(:new)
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

      it "plans every capability" do
        expect(io.string).to include("         run  Standardizing container/docker", "Dry-run complete for demo")
      end

      it "writes nothing" do
        expect(File).not_to exist(app_file("Dockerfile.dev"))
      end
    end

    context "with dry-run and the JSON format" do
      let(:document) { JSON.parse(io.string) }

      before do
        run_init(CommandOptionsHelper.command_options(mode: :dry_run, output: :json))
      end

      it "prints one document" do
        expect(io.string.lines.size).to eq(1)
      end

      it "lists every capability of a minimal app as missing" do
        expect(document["adapters"].map { |adapter| adapter["status"] }.uniq).to eq(["missing"])
      end

      it "names what the first capability would write" do
        expect(document["adapters"].first["changes"]).to include("path" => "Dockerfile.dev", "action" => "update")
      end

      it "writes nothing" do
        expect(File).not_to exist(app_file("Dockerfile.dev"))
      end
    end

    context "with dry-run and the JSON format on an app init already set up" do
      let(:document) { JSON.parse(io.string) }

      before do
        run_init
        io.truncate(0)
        io.rewind
        run_init(CommandOptionsHelper.command_options(mode: :dry_run, output: :json))
      end

      it "finds every capability present" do
        expect(document["adapters"].map { |adapter| adapter["status"] }.uniq).to eq(["present"])
      end
    end

    context "when the app has an aethor.yml without spec.api and no OpenAPI document yet" do
      before do
        File.write(
          app_file("aethor.yml"),
          "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata:\n  name: demo\nspec:\n  runtime: rails\n"
        )
        run_init
      end

      it "writes the document in that run" do
        expect(File).to exist(app_file("swagger/v1/swagger.yaml"))
      end

      it "points spec.api at it in the same run" do
        expect(YAML.safe_load_file(app_file("aethor.yml")).dig("spec", "api", "openapi"))
          .to eq("/api-docs/v1/swagger.yaml")
      end
    end

    context "when the app already has an aethor.yml the schema rejects" do
      let(:second_run) { StringIO.new }

      before do
        run_init
        File.write(app_file("aethor.yml"), File.read(app_file("aethor.yml")).sub("rails", "node"))
        run_init(CommandOptionsHelper.command_options, out: second_run)
      end

      it "warns although nothing is left to apply" do
        expect(second_run.string).to include("        warn  aethor.yml /spec/runtime:")
      end

      it "applies nothing" do
        expect(second_run.string).not_to include("Standardizing")
      end

      it "leaves the file as the operator wrote it" do
        expect(File.read(app_file("aethor.yml"))).to include("runtime: node")
      end
    end

    context "when not verbose" do
      before do
        run_init
      end

      it "hides the progress of each capability" do
        expect(io.string).not_to include("Standardizing")
      end

      it "reports completion" do
        expect(io.string).to include("          ok  Init complete for demo")
      end
    end

    context "when the app gets the gem" do
      before do
        run_init
      end

      it "adds aethorify to the Gemfile, which brings its generators and base classes" do
        expect(File.read(app_file("Gemfile"))).to include('gem "aethorify"')
      end

      it "does not copy the generators into the app" do
        expect(File).not_to exist(app_file("lib/generators/aethor"))
      end

      it "does not add the gems aethorify depends on" do
        expect(File.read(app_file("Gemfile"))).not_to include('gem "blueprinter"', 'gem "dry-validation"')
      end
    end

    context "when the app has copies from an older aethorify" do
      let(:legacy) { Aethorify::Apply::LegacyCopies.copies.to_h { |copy| [copy.path, copy] } }

      before do
        FileUtils.mkdir_p(app_file("lib/generators/aethor/endpoint"))
        File.write(app_file("lib/generators/aethor/endpoint/endpoint_generator.rb"), "# edited\n")
        FileUtils.mkdir_p(app_file("app/operations"))
        File.write(app_file("app/operations/operation_context.rb"), "# mine\n")
        File.write(app_file("app/operations/application_organizer.rb"), "# mine too\n")
        run_init
      end

      it "removes the generators, which the gem owns" do
        expect(File).not_to exist(app_file("lib/generators"))
      end

      it "keeps a base class the app changed" do
        expect(File.read(app_file("app/operations/application_organizer.rb"))).to eq("# mine too\n")
      end

      it "keeps the OperationContext a kept organizer uses" do
        expect(File.read(app_file("app/operations/operation_context.rb"))).to eq("# mine\n")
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
        expect(File.read(app_file("app/jobs/application_job.rb")))
          .to start_with("# Base of every background job.\n")
      end

      it "describes the Application class" do
        expect(File.read(app_file("config/application.rb"))).to include("  # The Rails application")
      end
    end

    context "when applying the container capability" do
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

      it "skips the container capability on a second run" do
        run_init(CommandOptionsHelper.command_options(verbosity: :verbose))
        expect(io.string).to include("        skip  Skipping container/docker (already present)")
      end
    end

    context "when force is true" do
      before do
        run_init(out: StringIO.new)
        run_init(CommandOptionsHelper.command_options(mode: :dry_run, scope: :force, verbosity: :verbose))
      end

      it "re-runs every capability" do
        expect(io.string).to include(
          "         run  Standardizing container/docker (force)",
          "         run  Standardizing quality/rspec_rubocop (force)",
          "Dry-run complete (force) for demo",
        )
      end

      it "does not skip the container capability" do
        expect(io.string).not_to include("Skipping container/docker")
      end
    end
  end

  describe "#call, with the adapters the app chooses" do
    def choose(body)
      File.write(app_file(".aethorify.yml"), body)
    end

    it "applies the adapter .aethorify.yml names" do
      choose("adapters:\n  api_docs: rswag_rapidoc\n")
      run_init
      expect(File.read(app_file("app/views/docs/index.html.erb"))).to include("rapi-doc")
    end

    it "does not write the default adapter's files" do
      choose("adapters:\n  api_docs: rswag_rapidoc\n")
      run_init
      expect(File).not_to exist(app_file("public/scalar/standalone.js"))
    end

    it "switches back to the default when the choice goes" do
      choose("adapters:\n  api_docs: rswag_rapidoc\n")
      run_init
      FileUtils.rm_f(app_file(".aethorify.yml"))
      run_init
      expect(File).not_to exist(app_file("public/rapidoc/rapidoc-min.js"))
    end

    it "stops on an adapter the capability does not have" do
      choose("adapters:\n  api_docs: redoc\n")
      expect { run_init }.to raise_error(described_class::Error, /no adapter redoc for api_docs/)
    end
  end

  # Characterization of `init`: the files it leaves in an app, and what it reports, pinned to the
  # snapshots in spec/fixtures/init/. A restructure must leave them as they are. After a change meant
  # to alter them, rewrite the snapshots and review their diff:
  #
  #   UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_spec.rb -e snapshot
  describe "#call, against the snapshots" do
    # @return [Hash] the files `init` leaves and the lines it reports
    def snapshot_of_init
      run_init(CommandOptionsHelper.command_options(verbosity: :verbose))
      { "files" => InitSnapshot.files_of(app_root), "report" => io.string.lines.map(&:rstrip) }
    end

    it "writes the files of the snapshot on a new app" do
      actual = snapshot_of_init
      expect(actual).to eq(InitSnapshot.expected("new_app", actual))
    end

    it "upgrades an app set up by 0.1.5 as the snapshot shows" do
      InitSnapshot.write_app(app_root, "app_0_1_5")
      actual = snapshot_of_init
      expect(actual).to eq(InitSnapshot.expected("app_0_1_5", actual))
    end
  end
end
