# frozen_string_literal: true

require "aethorify/release"
require "fileutils"

RSpec.describe Aethorify::Release do
  describe ".call" do
    include TmpRoot

    let(:commands) { [] }
    let(:runner) { FakeGitRunner.new(commands) }

    let(:expected_commands) do
      [
        ["git", "tag", "-a", "v0.1.1", "-m", "v0.1.1"],
        ["git", "push", "origin", "main"],
        ["git", "push", "origin", "v0.1.1"],
      ]
    end

    before do
      FileUtils.mkdir_p(File.join(root, "lib/aethorify"))
      File.write(File.join(root, "lib/aethorify/version.rb"), <<~RUBY)
        # frozen_string_literal: true
        module Aethorify
          VERSION = "0.1.1"
        end
      RUBY
    end

    it "returns the version and the tag" do
      expect(described_class.call(root: root, runner: runner)).to eq(version: "0.1.1", tag: "v0.1.1")
    end

    it "tags current VERSION and pushes main + tag" do
      described_class.call(root: root, runner: runner)
      expect(commands).to include(*expected_commands)
    end

    context "when not on main" do
      let(:runner) { FakeGitRunner.new(branch: "feature") }

      it "raises" do
        expect { described_class.call(root: root, runner: runner) }
          .to raise_error(described_class::Error, /requires branch "main"/)
      end
    end
  end
end
