# frozen_string_literal: true

RSpec.describe Aethorify::CLI::ToolRunner do
  let(:io) { StringIO.new }

  describe "#run" do
    context "when quiet and the tool succeeds" do
      subject(:tools) { described_class.new(io: io) }

      before do
        allow(Aethorify::Support::ProcessRunner).to receive(:capture).and_return(ToolResult.ok("lots of output"))
      end

      it "is true" do
        expect(tools.run("bundle", "install", chdir: "/app")).to be(true)
      end

      it "keeps the output of the tool" do
        tools.run("bundle", "install", chdir: "/app")
        expect(io.string).to be_empty
      end

      it "runs the tool in the directory asked for" do
        tools.run("bundle", "install", chdir: "/app")
        expect(Aethorify::Support::ProcessRunner).to have_received(:capture).with("bundle", "install", chdir: "/app")
      end
    end

    context "when quiet and the tool fails" do
      subject(:tools) { described_class.new(io: io) }

      before do
        allow(Aethorify::Support::ProcessRunner)
          .to receive(:capture)
          .and_return(ToolResult.failed("Could not find gem"))
      end

      it "is false" do
        expect(tools.run("bundle", "install")).to be(false)
      end

      it "prints what the tool reported" do
        tools.run("bundle", "install")
        expect(io.string).to include("Could not find gem")
      end
    end

    context "when streaming" do
      subject(:tools) { described_class.new(io: io, output: :stream) }

      it "shows what the tool prints" do
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
        tools.run("bundle", "install", chdir: "/app")
        expect(Aethorify::Support::ProcessRunner).to have_received(:stream).with("bundle", "install", chdir: "/app")
      end

      it "is true when the tool succeeds" do
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(true)
        expect(tools.run("bundle", "install", chdir: "/app")).to be(true)
      end

      it "is false when the tool fails or cannot start" do
        allow(Aethorify::Support::ProcessRunner).to receive(:stream).and_return(nil)
        expect(tools.run("missing")).to be(false)
      end
    end
  end

  describe "#quiet" do
    it "returns the flags when the tools run quietly" do
      expect(described_class.new.quiet("--quiet")).to eq(["--quiet"])
    end

    it "returns no flags when the tools stream" do
      expect(described_class.new(output: :stream).quiet("--quiet")).to eq([])
    end
  end
end
