# frozen_string_literal: true

RSpec.describe Aethorify::Standardize::LegacyCopies do
  include TmpRoot

  let(:mode) { :apply }
  let(:context) { Aethorify::Standardize::ApplyContext.new(root: root, mode: mode) }

  let(:generator) do
    described_class::Copy.new(path: "lib/generators/aethor/page/page_generator.rb", force: "convention", digests: [])
  end

  # The manifest holds digests, not bodies, so the specs register the digest of a body they write.
  let(:copy) do
    described_class::Copy.new(
      path: "app/operations/application_operation.rb",
      force: "skip_existing",
      digests: [Digest::SHA256.hexdigest("# as init wrote it\n")],
    )
  end

  def write(path, body)
    full = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, body)
  end

  def remove
    described_class.new(context).remove([copy, generator])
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
    it "is true while the app has a generator the docs domain removes" do
      write("lib/generators/aethor/page/page_generator.rb", "# any\n")
      expect(described_class.pending?(root, :docs)).to be(true)
    end

    it "is false without copies" do
      expect(described_class.pending?(root, :context)).to be(false)
    end
  end
end
