# frozen_string_literal: true

require "aethorify/bump"
require "fileutils"

RSpec.describe Aethorify::Bump do
  describe ".call" do
    include TmpRoot

    let(:date) { Date.new(2026, 9, 8) }

    before do
      FileUtils.mkdir_p(File.join(root, "lib/aethorify"))
      File.write(File.join(root, "lib/aethorify/version.rb"), <<~RUBY)
        # frozen_string_literal: true
        module Aethorify
          VERSION = "0.1.0"
        end
      RUBY
      File.write(File.join(root, "CHANGELOG.md"), <<~MD)
        ## [Unreleased]

        ### Added

        - New thing

        ## [0.1.0] - 2026-09-01

        - First cut
      MD
      File.write(File.join(root, "README.md"), <<~MD)
        gem "aethorify", "~> 0.1.0"
        gem "aethorify", git: "git@github.com:aethorframework/aethorify.git", tag: "v0.1.0"
      MD
    end

    def bump(**options)
      described_class.call("patch", root: root, date: date, **options)
    end

    def attempt_release
      bump(mode: :release, runner: runner)
    rescue described_class::Error
      nil
    end

    def release_commands
      [
        ["git", "commit", "-m", "Release v0.1.1"],
        %w[git tag -a v0.1.1 -m v0.1.1],
        %w[git push origin main],
        %w[git push origin v0.1.1]
      ]
    end

    def read(path)
      File.read(File.join(root, path))
    end

    it "returns from/to versions" do
      expect(bump).to include(from: "0.1.0", to: "0.1.1", released: false)
    end

    it "updates VERSION" do
      bump
      expect(read("lib/aethorify/version.rb")).to include('VERSION = "0.1.1"')
    end

    context "when changelog has Unreleased entries" do
      before do
        bump
      end

      it "folds Unreleased into the new changelog section" do
        expect(read("CHANGELOG.md")).to include("## [Unreleased]\n\n## [0.1.1] - 2026-09-08")
      end

      it "keeps the Unreleased entries" do
        expect(read("CHANGELOG.md")).to include("- New thing")
      end

      it "keeps the previous release section" do
        expect(read("CHANGELOG.md")).to include("## [0.1.0] - 2026-09-01")
      end
    end

    context "with README pins" do
      before do
        bump
      end

      it "refreshes the version constraint" do
        expect(read("README.md")).to include("~> 0.1.1")
      end

      it "refreshes the git tag" do
        expect(read("README.md")).to include('tag: "v0.1.1"')
      end
    end

    context "when Gemfile.lock has the path gem" do
      let(:result) { bump }

      before do
        File.write(File.join(root, "Gemfile.lock"), <<~LOCK)
          PATH
            remote: .
            specs:
              aethorify (0.1.0)

          CHECKSUMS
            aethorify (0.1.0)
        LOCK
        result
      end

      it "reports Gemfile.lock among the paths" do
        expect(result[:paths]).to include("Gemfile.lock")
      end

      it "syncs the path gem version" do
        expect(read("Gemfile.lock")).to include("aethorify (0.1.1)")
      end

      it "drops the old path gem version" do
        expect(read("Gemfile.lock")).not_to include("aethorify (0.1.0)")
      end
    end

    context "when target is not greater than current" do
      it "raises" do
        expect { described_class.call("0.1.0", root: root, date: date) }
          .to raise_error(described_class::Error, /must be greater/)
      end
    end

    context "when Unreleased is empty" do
      before do
        File.write(File.join(root, "CHANGELOG.md"), <<~MD)
          ## [0.1.0] - 2026-09-01

          - First cut
        MD
      end

      it "inserts a placeholder note" do
        described_class.call("0.2.0", root: root, date: date)
        expect(read("CHANGELOG.md")).to include("- _(add release notes before tagging)_")
      end
    end

    context "with mode: :release" do
      let(:commands) { [] }
      let(:runner) { FakeGitRunner.new(commands) }
      let!(:result) { bump(mode: :release, runner: runner) }

      it "reports the release" do
        expect(result).to include(released: true, tag: "v0.1.1", to: "0.1.1")
      end

      it "commits, tags, and pushes" do
        expect(commands).to include(*release_commands)
      end
    end

    context "when releasing and not on main" do
      let(:runner) { FakeGitRunner.new(branch: "feature") }

      it "raises" do
        expect { bump(mode: :release, runner: runner) }
          .to raise_error(described_class::Error, /requires branch "main"/)
      end

      it "does not write the version" do
        expect { attempt_release }.not_to(change { read("lib/aethorify/version.rb") })
      end
    end

    context "when releasing with a dirty worktree" do
      let(:runner) { FakeGitRunner.new(porcelain: " M README.md") }

      it "raises" do
        expect { bump(mode: :release, runner: runner) }
          .to raise_error(described_class::Error, /working tree not clean/)
      end
    end
  end
end
