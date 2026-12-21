# frozen_string_literal: true

RSpec.describe Aethorify::CLI::JsonReporter do
  subject(:reporter) { described_class.new(io: io) }

  let(:io) { StringIO.new }
  let(:document) { JSON.parse(io.string) }

  let(:report) do
    Aethorify::Apply::Report.new(
      outcomes: [
        Aethorify::Apply::PathOutcome.changed("Dockerfile.dev"),
        Aethorify::Apply::PathOutcome.removed("doc/context.md"),
        Aethorify::Apply::PathOutcome.skipped("bin/setup")
      ]
    )
  end

  describe "#ok" do
    before do
      reporter.capability_running("container/docker")
      reporter.report(report)
      reporter.capability_skipped("ruby/mise")
      reporter.warn("Would apply api_docs/rswag_scalar after container (missing_routes)")
      reporter.ok("Dry-run complete")
    end

    it "prints one document and nothing else" do
      expect(io.string.lines.size).to eq(1)
    end

    it "carries the version of the document" do
      expect(document["version"]).to eq(1)
    end

    it "lists an adapter init would apply as missing" do
      expect(document["adapters"].first).to include("adapter" => "container/docker", "status" => "missing")
    end

    it "lists what a missing adapter would change, the skipped files left out" do
      expect(document["adapters"].first["changes"]).to eq(
        [{ "path" => "Dockerfile.dev", "action" => "update" }, { "path" => "doc/context.md", "action" => "remove" }],
      )
    end

    it "lists an adapter init leaves alone as present" do
      expect(document["adapters"].last).to eq("adapter" => "ruby/mise", "status" => "present", "changes" => [])
    end

    it "keeps the warnings" do
      expect(document["warnings"]).to eq(["Would apply api_docs/rswag_scalar after container (missing_routes)"])
    end
  end

  describe "#holds" do
    let(:hold) do
      Aethorify::Capabilities::Hold.new(
        changed: %w[app/controllers/docs_controller.rb],
        paths: %w[app/controllers/docs_controller.rb app/views/docs/index.html.erb]
      )
    end

    let(:listed) do
      { "adapter" => "api_docs/rswag_scalar", "paths" => hold.paths, "changed" => hold.changed }
    end

    it "lists the files an adapter left alone, with the ones the app changed" do
      reporter.holds("api_docs/rswag_scalar", [hold])
      reporter.ok("Dry-run complete")
      expect(document["holds"]).to eq([listed])
    end

    it "is empty when no adapter left files alone" do
      reporter.ok("Dry-run complete")
      expect(document["holds"]).to eq([])
    end
  end

  describe "#gaps" do
    let(:gap) { Aethorify::Capabilities::Gap.new(path: "spec/swagger_helper.rb", missing: %w[OpenapiComponents]) }

    it "lists the files an adapter kept that lack what the others use" do
      reporter.gaps("api_docs/rswag_scalar", [gap])
      reporter.ok("Dry-run complete")
      expect(document["gaps"]).to eq(
        [{ "adapter" => "api_docs/rswag_scalar", "path" => "spec/swagger_helper.rb", "missing" => %w[OpenapiComponents] }],
      )
    end

    it "is empty when no adapter kept such a file" do
      reporter.ok("Dry-run complete")
      expect(document["gaps"]).to eq([])
    end
  end

  describe "other status lines" do
    it "prints none" do
      reporter.run("anything")
      reporter.error("failed")
      expect(io.string).to be_empty
    end
  end
end
