# frozen_string_literal: true

RSpec.describe Aethorify::Apply::LegacyCopies do
  include TmpRoot

  let(:mode) { :apply }
  let(:context) { Aethorify::Apply::Context.new(root: root, mode: mode) }
  let(:retired) { { status: "retired", capability: "api", erb: false } }

  let(:generator) do
    Aethorify::Apply::FileHistory::Entry.new(
      path: "lib/generators/aethor/page/page_generator.rb",
      force: "convention",
      versions: [],
      **retired,
    )
  end

  let(:copy) do
    Aethorify::Apply::FileHistory::Entry.new(
      path: "app/controllers/concerns/json_api.rb",
      force: "skip_existing",
      versions: ["# as init wrote it\n"],
      **retired,
    )
  end

  def write(path, body)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, body)
  end

  def remove
    described_class.new(root, {}).remove(context, [copy, generator])
  end

  describe "#remove" do
    it "removes a copy the app never changed" do
      write(copy.path, "# as init wrote it\n")
      remove
      expect(File).not_to exist(File.join(root, copy.path))
    end

    it "keeps a copy the app changed" do
      write(copy.path, "# mine\n")
      remove
      expect(File.read(File.join(root, copy.path))).to eq("# mine\n")
    end

    it "removes a generator even when the app changed it" do
      write(generator.path, "# edited\n")
      remove
      expect(File).not_to exist(File.join(root, "lib/generators"))
    end

    it "keeps the top-level directory the copies leave empty" do
      write(generator.path, "# edited\n")
      remove
      expect(File).to be_directory(File.join(root, "lib"))
    end

    it "reports each removal" do
      write(copy.path, "# as init wrote it\n")
      expect(remove.first.verbose_message(changed_label: "Updated")).to eq(["ok", "Removed #{copy.path}"])
    end

    context "with the start script of earlier versions" do
      def remove_script
        described_class
          .new(root, {})
          .remove(context, [Aethorify::Apply::FileHistory.entry("bin/docker-entrypoint.dev")])
      end

      before do
        write("bin/docker-entrypoint.dev", "#!/bin/bash -e\n")
      end

      it "keeps it while a Dockerfile.dev the app changed starts it" do
        write("Dockerfile.dev", "FROM ruby\nENTRYPOINT [\"/rails/bin/docker-entrypoint.dev\"]\n")
        remove_script
        expect(File).to exist(File.join(root, "bin/docker-entrypoint.dev"))
      end

      it "removes it once Dockerfile.dev starts another script" do
        write("Dockerfile.dev", "FROM ruby\nENTRYPOINT [\"/rails/bin/entrypoint.dev\"]\n")
        remove_script
        expect(File).not_to exist(File.join(root, "bin/docker-entrypoint.dev"))
      end
    end

    context "with a dry run" do
      let(:mode) { :dry_run }

      it "leaves the files" do
        write(copy.path, "# as init wrote it\n")
        remove
        expect(File).to exist(File.join(root, copy.path))
      end
    end
  end

  describe ".pending?" do
    it "is true while the app has a generator the api capability removes" do
      write("lib/generators/aethor/page/page_generator.rb", "# any\n")
      expect(described_class.pending?(root, Aethorify::Apply::FileHistory.retired("api"))).to be(true)
    end

    it "is false without copies" do
      expect(described_class.pending?(root, Aethorify::Apply::FileHistory.retired("operations"))).to be(false)
    end
  end
end
