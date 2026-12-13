# frozen_string_literal: true

require_relative "../../../dev/file_history"

# A repository whose main has two commits, and a branch off the first with two more: what a pull
# request looks like before its squash merge.
RSpec.describe Dev::FileHistory::Git do
  include TmpRoot

  subject(:git) { described_class.new(root, base: "main") }

  def run(*args)
    out, status = Open3.capture2e(
      "git",
      "-C",
      root,
      "-c",
      "user.name=t",
      "-c",
      "user.email=t@example.com",
      "-c",
      "commit.gpgsign=false",
      *args,
    )
    raise out unless status.success?

    out.strip
  end

  def commit(message)
    File.write(File.join(root, "file"), message)
    run("add", "file")
    run("commit", "-q", "-m", message)
    run("rev-parse", "HEAD")
  end

  let!(:first) do
    run("init", "-q", "-b", "main")
    commit("first")
  end

  describe "#commits" do
    context "when HEAD is a branch" do
      let!(:tip) do
        run("checkout", "-q", "-b", "feature")
        commit("work in progress")
        commit("done")
      end

      it "takes main up to where the branch left it, then the branch's last commit" do
        expect(git.commits).to eq([first, tip])
      end

      it "leaves out what main got after the branch left it" do
        run("checkout", "-q", "main")
        commit("later on main")
        run("checkout", "-q", "feature")
        expect(git.commits).to eq([first, tip])
      end
    end

    context "when HEAD is main, after a squash merge" do
      it "takes every commit of main" do
        squash = commit("squashed")
        expect(git.commits).to eq([first, squash])
      end
    end

    context "when origin is a fork and the base repository is another remote" do
      subject(:git) { described_class.new(root) }

      let!(:upstream) { commit("main of the base repository") }

      let!(:tip) do
        run("checkout", "-q", "-b", "feature")
        commit("done")
      end

      before do
        run("remote", "add", "origin", "git@github.com:someone/aethorify.git")
        run("remote", "add", "upstream", "https://github.com/aethorframework/aethorify.git")
        run("update-ref", "refs/remotes/origin/main", first)
        run("update-ref", "refs/remotes/upstream/main", upstream)
      end

      it "takes the history of the base repository's main" do
        expect(git.commits).to eq([first, upstream, tip])
      end
    end

    context "without the base branch" do
      subject(:git) { described_class.new(root, base: "missing") }

      it "takes every commit of HEAD" do
        second = commit("second")
        expect(git.commits).to eq([first, second])
      end
    end
  end
end
