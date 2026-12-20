# frozen_string_literal: true

RSpec.shared_examples "a CLI command" do |argv:, command_class:|
  describe argv.join(" ") do
    let(:command) { instance_double(command_class, call: nil) }

    before do
      allow(command_class).to receive(:new).and_return(command)
      allow(Dir).to receive(:pwd).and_return("/work/app")
    end

    it "returns success" do
      expect(described_class.run(argv)).to eq(0)
    end

    it "runs the command" do
      described_class.run(argv)
      expect(command).to have_received(:call)
    end

    it "runs the command in the current directory" do
      described_class.run(argv)
      expect(command_class).to have_received(:new).with(hash_including(root: "/work/app"))
    end

    it "forwards dry-run and verbose flags" do
      described_class.run([*argv, "--dry-run", "-v"])
      expect(command_class)
        .to have_received(:new)
        .with(hash_including(options: an_object_having_attributes(dry_run?: true, verbose?: true)))
    end

    it "shows its own help" do
      expect { described_class.run([*argv, "--help"]) }.to output(/\AUsage:\s+aethorify #{argv.join(" ")}\n/).to_stdout
    end

    it "does not run when showing help" do
      CaptureStreams.call { described_class.run([*argv, "--help"]) }
      expect(command).not_to have_received(:call)
    end
  end
end
