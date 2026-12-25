# frozen_string_literal: true

require_relative "../../dev/file_history"

# A checkout with one adapter whose page main released as v1, and a branch that changes it to v2: the
# file the generator writes must not depend on whether v2 is committed yet, since CI regenerates it
# from the pushed commit.
RSpec.describe Dev::FileHistory do
  include TmpRoot

  let(:adapter) { File.join(root, "lib/aethorify/capabilities/docs/page") }
  let(:output) { File.join(root, described_class::OUTPUT) }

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

  def write_page(body)
    File.write(File.join(adapter, "templates/index.html"), body)
  end

  def commit_page(body)
    write_page(body)
    commit(body.strip)
  end

  def commit(message)
    run("add", "-A")
    run("commit", "-q", "-m", message)
  end

  def generate
    described_class.new(root).call
    YAML.safe_load_file(output)
  end

  before do
    FileUtils.mkdir_p([File.join(adapter, "templates"), File.dirname(output)])
    File.write(File.join(adapter, "adapter.yml"), <<~YAML)
      capability: docs
      adapter: page
      files:
      - path: public/index.html
        source: index.html
        force: skip_existing
    YAML
    run("init", "-q", "-b", "main")
    run("remote", "add", "origin", "git@github.com:aethorframework/aethorify.git")
    write_page("v1\n")
    commit("release v1")
    run("update-ref", "refs/remotes/origin/main", "HEAD")
    run("checkout", "-q", "-b", "feature")
    write_page("v2\n")
  end

  describe "Entry#retired_record" do
    let(:entry) do
      described_class::Entry.new(
        capability: "docs",
        path: "public/a.js",
        source: "a.js",
        force: "skip_existing",
        default: false,
        upstream: nil,
      )
    end

    it "records the versions of a small file" do
      expect(entry.retired_record(["v1\n"])).to include("versions" => ["v1\n"])
    end

    it "records the SHA-256 of each version when one is large, and not the versions" do
      large = "x" * (described_class::LARGE + 1)
      expect(entry.retired_record(["v1\n", large]))
        .to include("digests" => [Digest::SHA256.hexdigest("v1\n"), Digest::SHA256.hexdigest(large)])
        .and(satisfy { |record| !record.key?("versions") })
    end
  end

  describe "#call" do
    it "records the version main released as an earlier one" do
      expect(generate.dig("public/index.html", "versions")).to eq(["v1\n"])
    end

    it "writes the same file before and after the change is committed" do
      before_commit = generate
      commit("v2")
      expect(generate).to eq(before_commit)
    end

    # What CI saw: the branch has a commit with v2, the next change (v3) is regenerated before its commit.
    it "writes the same file before and after a later change on the branch is committed" do
      commit("v2")
      write_page("v3\n")
      before_commit = generate
      commit("v3")
      expect(generate).to eq(before_commit)
    end

    it "leaves out the branch's intermediate versions" do
      commit("v2")
      generated = generate
      commit_page("v3\n")
      commit_page("v2\n")
      expect(generate).to eq(generated)
    end
  end
end
