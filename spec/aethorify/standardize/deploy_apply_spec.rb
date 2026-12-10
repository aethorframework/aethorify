# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::DeployApply do
  include TmpRoot

  subject(:apply) { described_class.new(context) }

  let(:verify) { File.read(File.join(root, ".github/workflows/verify.yml")) }
  let(:workflows) { File.join(root, ".github/workflows") }

  let(:context) do
    Aethorify::Standardize::ApplyContext.new(
      root: root,
      mode: :apply,
      vars: { "app_alias" => "core", "workspace_name" => "acme" }
    )
  end

  before do
    FileUtils.mkdir_p(workflows)
    File.write(File.join(root, "Dockerfile"), "FROM ruby\n")
  end

  describe "#ready_error" do
    it "requires a production Dockerfile" do
      FileUtils.rm_f(File.join(root, "Dockerfile"))
      expect(apply.ready_error).to eq(:missing_dockerfile)
    end
  end

  describe "#report" do
    context "when no other workflow scans the code" do
      it "writes the full verify workflow" do
        apply.report
        expect(verify).to include("Lint and Security", "brakeman", "bundle-audit", "reek", "rspec")
      end
    end

    context "with a new service" do
      before do
        apply.report
      end

      it "prepares the database, which also works before db/schema.rb exists" do
        expect(verify).to include("run: bin/rails db:prepare")
      end

      it "reads the Ruby version without the ruby- prefix Rails writes" do
        expect(File.read(File.join(workflows, "image.yml"))).to include("sed 's/^ruby-//' .ruby-version")
      end
    end

    context "when another workflow already runs Brakeman" do
      before do
        File.write(File.join(workflows, "ci.yml"), "jobs:\n  scan_ruby:\n    - run: bin/brakeman\n")
      end

      it "reduces verify to lint and tests" do
        apply.report
        expect(verify).to include("name: Lint\n", "rubocop", "reek", "rspec")
      end

      it "drops the security scans from verify" do
        apply.report
        expect(verify).not_to include("brakeman", "bundle-audit")
      end

      it "reports the other workflow" do
        apply.report
        expect(apply.foreign_workflows).to be(true)
      end
    end

    context "when Rails wrote its ci.yml with older actions" do
      before do
        File.write(
          File.join(workflows, "ci.yml"),
          "jobs:\n  scan_ruby:\n    steps:\n      - uses: actions/checkout@v6\n",
        )
        apply.report
      end

      it "moves them to the majors of the templates" do
        expect(File.read(File.join(workflows, "ci.yml"))).to include("uses: actions/checkout@v7\n")
      end
    end

    context "when another workflow does not scan the code" do
      before { File.write(File.join(workflows, "docs.yml"), "jobs: {}\n") }

      it "writes the full verify workflow" do
        apply.report
        expect(verify).to include("brakeman")
      end
    end
  end
end
