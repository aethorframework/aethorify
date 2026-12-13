# frozen_string_literal: true

RSpec.describe Aethorify::Capabilities::Automation::LefthookGithubActions::Adapter do
  include TmpRoot

  subject(:adapter) { described_class.new(context) }

  let(:verify) { File.read(File.join(root, ".github/workflows/verify.yml")) }
  let(:workflows) { File.join(root, ".github/workflows") }

  let(:context) do
    Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "core", "workspace_name" => "acme" })
  end

  before do
    FileUtils.mkdir_p(workflows)
    File.write(File.join(root, "Gemfile"), %(source "https://rubygems.org"\ngem "rails"\n))
    File.write(File.join(root, "Dockerfile"), "FROM ruby\n")
  end

  describe "#ready_error" do
    it "requires a production Dockerfile" do
      FileUtils.rm_f(File.join(root, "Dockerfile"))
      expect(adapter.ready_error).to eq(:missing_dockerfile)
    end

    it "waits for the container capability when the Dockerfile is missing" do
      expect(adapter.ready_after).to eq(missing_dockerfile: "container")
    end
  end

  describe "#apply" do
    it "runs Brakeman without a pager, since lefthook gives commands a PTY" do
      adapter.apply
      run = YAML.load_file(File.join(root, "lefthook.yml")).dig("pre-push", "commands", "brakeman", "run")
      expect(run).to include("--no-pager")
    end

    context "when no other workflow scans the code" do
      it "writes the full verify workflow" do
        adapter.apply
        expect(verify).to include("Lint and Security", "brakeman", "bundle-audit", "reek", "rspec")
      end
    end

    context "with a new service" do
      before do
        adapter.apply
      end

      it "prepares the database, which also works before db/schema.rb exists" do
        expect(verify).to include("run: bin/rails db:prepare")
      end

      it "reads the Ruby version without the ruby- prefix Rails writes" do
        expect(File.read(File.join(workflows, "image.yml"))).to include("sed 's/^ruby-//' .ruby-version")
      end

      it "adds lefthook" do
        expect(File.read(File.join(root, "Gemfile"))).to include(%(gem "lefthook"))
      end
    end

    context "when another workflow already runs Brakeman" do
      before do
        File.write(File.join(workflows, "ci.yml"), "jobs:\n  scan_ruby:\n    - run: bin/brakeman\n")
        adapter.apply
      end

      it "reduces verify to lint and tests" do
        expect(verify).to include("name: Lint\n", "rubocop", "reek", "rspec")
      end

      it "drops the security scans from verify" do
        expect(verify).not_to include("brakeman", "bundle-audit")
      end
    end

    context "when Rails wrote its ci.yml with older actions" do
      before do
        File.write(
          File.join(workflows, "ci.yml"),
          "jobs:\n  scan_ruby:\n    steps:\n      - uses: actions/checkout@v6\n",
        )
        adapter.apply
      end

      it "moves them to the majors of the templates" do
        expect(File.read(File.join(workflows, "ci.yml"))).to include("uses: actions/checkout@v7\n")
      end
    end

    context "when another workflow does not scan the code" do
      before do
        File.write(File.join(workflows, "docs.yml"), "jobs: {}\n")
      end

      it "writes the full verify workflow" do
        adapter.apply
        expect(verify).to include("brakeman")
      end
    end
  end

  describe "#present?" do
    before do
      adapter.apply
    end

    it "is true after it applies" do
      expect(adapter.present?).to be(true)
    end

    # The versions of verify.yml read `security`, a var only this adapter passes.
    it "is false while verify.yml is a version an earlier aethorify wrote" do
      earlier = Aethorify::Apply::FileHistory::ENTRIES.fetch(".github/workflows/verify.yml").versions.last
      vars = context.vars.merge(security: true)
      File.write(File.join(workflows, "verify.yml"), Aethorify::Apply::TemplateBody.render_erb(earlier, vars))
      expect(adapter.present?).to be(false)
    end
  end

  describe "#warnings" do
    it "asks to install the hooks after a change" do
      expect(adapter.warnings(adapter.apply)).to eq(["Run: bundle exec lefthook install -f"])
    end
  end
end
