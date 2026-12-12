# frozen_string_literal: true

RSpec.describe Aethorify::CLI::RubyChanges do
  include TmpRoot

  subject(:changes) { described_class.new(root) }

  let(:status) { "?? app/models/user.rb\n?? app/models/group.rb\n M config/routes.rb\n?? README.md\n" }

  def write(path, body)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, body)
  end

  before do
    write("app/models/user.rb", "class User; end\n")
    write("app/models/group.rb", "class Group; end\n")
    write("config/routes.rb", "# routes\n")
    allow(Aethorify::Support::ProcessRunner)
      .to receive(:capture)
      .with("git", any_args)
      .and_return(ToolResult.ok(status))
    allow(Aethorify::Support::ProcessRunner)
      .to receive(:capture)
      .with(*described_class::RUBOCOP, any_args)
      .and_return(ToolResult.ok)
  end

  describe "#snapshot" do
    it "lists the new and modified Ruby files that git reports" do
      expect(changes.snapshot.keys).to eq(%w[app/models/user.rb app/models/group.rb config/routes.rb])
    end

    it "asks git for the status of every file" do
      changes.snapshot
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture)
        .with("git", "status", "--porcelain", "--untracked-files=all", chdir: root)
    end

    it "is empty outside a git checkout" do
      allow(Aethorify::Support::ProcessRunner)
        .to receive(:capture)
        .with("git", any_args)
        .and_return(ToolResult.failed("not a git repository"))
      expect(changes.snapshot).to eq({})
    end
  end

  describe "#autocorrect" do
    it "corrects only the files that changed since the snapshot" do
      before = changes.snapshot
      write("app/models/group.rb", "class Group\nend\n")
      changes.autocorrect(before)
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture).with(*described_class::RUBOCOP, "app/models/group.rb", chdir: root)
    end

    it "is true when RuboCop reports no offenses" do
      before = changes.snapshot
      write("app/models/group.rb", "class Group\nend\n")
      expect(changes.autocorrect(before)).to be(true)
    end

    it "corrects a file that was already new when a command changes it again" do
      before = changes.snapshot
      write("app/models/user.rb", "class User\n  def name; end\nend\n")
      changes.autocorrect(before)
      expect(Aethorify::Support::ProcessRunner)
        .to have_received(:capture).with(*described_class::RUBOCOP, "app/models/user.rb", chdir: root)
    end

    it "is true when nothing changed" do
      expect(changes.autocorrect(changes.snapshot)).to be(true)
    end

    it "does not run RuboCop when nothing changed" do
      changes.autocorrect(changes.snapshot)
      expect(Aethorify::Support::ProcessRunner)
        .not_to have_received(:capture)
        .with(*described_class::RUBOCOP, any_args)
    end

    it "is false when RuboCop still reports offenses" do
      allow(Aethorify::Support::ProcessRunner)
        .to receive(:capture)
        .with(*described_class::RUBOCOP, any_args)
        .and_return(ToolResult.failed)
      expect(changes.autocorrect({})).to be(false)
    end
  end
end
