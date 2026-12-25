# frozen_string_literal: true

require_relative "../../dev/sandbox"

RSpec.describe Dev::Sandbox do
  include TmpRoot

  subject(:sandbox) { described_class.new(root: root, home: home, io: io, runner: runner) }

  let(:io) { StringIO.new }
  let(:runner) { class_double(Aethorify::Support::ProcessRunner, capture: ToolResult.ok(""), stream: true) }
  let(:home) { File.join(root, "sandbox") }
  let(:package) { File.join(home, "aethorify-#{Aethorify::VERSION}.gem") }

  describe "#call" do
    it "builds the gem into the sandbox" do
      sandbox.call([])
      expect(runner).to have_received(:capture).with(
        RbConfig.ruby, "-S", "gem", "build", "aethorify.gemspec", "--silent", "--output", package, chdir: root, env: {}
      )
    end

    it "installs the gem in the sandbox" do
      sandbox.call([])
      expect(runner).to have_received(:capture).with(
        RbConfig.ruby, "-S", "gem", "install", package, "--no-document", "--silent", chdir: root, env: sandbox.env
      )
    end

    it "only installs without arguments" do
      sandbox.call([])
      expect(runner).not_to have_received(:stream)
    end

    it "runs the sandbox aethorify in the apps directory" do
      sandbox.call(%w[new cart])
      expect(runner)
        .to have_received(:stream)
        .with(File.join(home, "gems/bin/aethorify"), "new", "cart", chdir: File.join(home, "apps"), env: sandbox.env)
    end

    it "is false when aethorify fails" do
      allow(runner).to receive(:stream).and_return(false)
      expect(sandbox.call(%w[new cart])).to be(false)
    end

    it "replaces an app left by an earlier run" do
      FileUtils.mkdir_p(File.join(home, "apps/cart"))
      sandbox.call(%w[new cart])
      expect(File).not_to exist(File.join(home, "apps/cart"))
    end

    it "warns about untracked files that do not ship" do
      allow(runner).to receive(:capture).with("git", any_args).and_return(ToolResult.ok("lib/aethorify/new.rb\n"))
      sandbox.call([])
      expect(io.string).to include("warn   lib/aethorify/new.rb is untracked: it does not ship")
    end

    it "fails when the gem cannot be built" do
      allow(runner)
        .to receive(:capture)
        .with(RbConfig.ruby, "-S", "gem", "build", any_args)
        .and_return(ToolResult.failed("bad gemspec"))
      expect { sandbox.call([]) }.to raise_error(described_class::Error, /gem build failed\nbad gemspec/)
    end
  end

  describe "#build" do
    it "installs without running aethorify" do
      sandbox.build
      expect(runner).not_to have_received(:stream)
    end

    it "says the gem is installed" do
      sandbox.build
      expect(io.string).to include("ok     aethorify #{Aethorify::VERSION} installed")
    end

    context "when the Gemfile takes gems from a local path" do
      def kit = File.join(root, "kit")

      def kit_package = File.join(home, "dependencies", "aethor-cli-kit.gem")

      def build_params
        [
          RbConfig.ruby,
          "-S",
          "gem",
          "build",
          "aethor-cli-kit.gemspec",
          "--silent",
          "--output",
          kit_package,
          chdir: kit,
          env: {},
        ]
      end

      before do
        FileUtils.mkdir_p(kit)
        FileUtils.touch(File.join(kit, "aethor-cli-kit.gemspec"))
        File.write(File.join(root, "Gemfile"), <<~RUBY)
          source "https://rubygems.org"
          gem "aethor-cli-kit", path: "kit"
          gem "rake"
        RUBY
      end

      it "builds the dependency from its checkout" do
        sandbox.build
        expect(runner).to have_received(:capture).with(*build_params)
      end

      it "installs the dependency in the sandbox gems" do
        sandbox.build
        expect(runner).to have_received(:capture).with(
          RbConfig.ruby, "-S", "gem", "install", kit_package, "--no-document", "--silent", chdir: kit, env: sandbox.env
        )
      end

      it "installs the dependency before the gem" do
        sandbox.build
        expect(io.string).to match(/gem install aethor-cli-kit\.gem .*gem install aethorify-/m)
      end

      it "installs the dependencies of a dependency first" do
        FileUtils.mkdir_p(File.join(root, "base"))
        FileUtils.touch(File.join(root, "base/base-kit.gemspec"))
        File.write(File.join(kit, "Gemfile"), %(gem "base-kit", path: "../base"\n))
        sandbox.build
        expect(io.string).to match(/gem install base-kit\.gem .*gem install aethor-cli-kit\.gem /m)
      end

      it "fails when the checkout has no gemspec" do
        FileUtils.rm(File.join(kit, "aethor-cli-kit.gemspec"))
        expect { sandbox.build }.to raise_error(described_class::Error, "no gemspec in #{kit}")
      end
    end
  end

  describe "#rebuild" do
    it "removes the installed gems first" do
      FileUtils.mkdir_p(File.join(home, "gems/gems/aethorify-0.0.1"))
      sandbox.rebuild
      expect(File).not_to exist(File.join(home, "gems/gems/aethorify-0.0.1"))
    end
  end

  describe "#reset" do
    it "removes the apps and keeps the installed gems" do
      FileUtils.mkdir_p([File.join(home, "apps/cart"), File.join(home, "gems")])
      sandbox.reset
      expect([File.exist?(File.join(home, "apps")), File.exist?(File.join(home, "gems"))]).to eq([false, true])
    end
  end

  describe ".default_home" do
    it "is the aethorify sandbox in the user cache directory" do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("AETHORIFY_SANDBOX").and_yield
      allow(ENV).to receive(:fetch).with("XDG_CACHE_HOME").and_return("/cache")
      expect(described_class.default_home).to eq("/cache/aethorify/sandbox")
    end

    it "is AETHORIFY_SANDBOX when it is set" do
      allow(ENV).to receive(:fetch).with("AETHORIFY_SANDBOX").and_return("/elsewhere")
      expect(described_class.default_home).to eq("/elsewhere")
    end
  end

  describe "#env" do
    it "installs gems in the sandbox" do
      expect(sandbox.env).to include("GEM_HOME" => File.join(home, "gems"))
    end

    it "still finds the gems of the machine" do
      expect(sandbox.env.fetch("GEM_PATH").split(File::PATH_SEPARATOR)).to include(File.join(home, "gems"), *Gem.path)
    end

    it "puts the sandbox executables first" do
      expect(sandbox.env.fetch("PATH")).to start_with(File.join(home, "gems/bin"))
    end
  end

  describe "#shell" do
    it "opens in the app directory" do
      FileUtils.mkdir_p(File.join(home, "apps/cart"))
      expect(sandbox.shell("cart").first).to eq(File.join(home, "apps/cart"))
    end

    it "opens in the apps directory without a name" do
      FileUtils.mkdir_p(File.join(home, "apps"))
      expect(sandbox.shell.first).to eq(File.join(home, "apps"))
    end

    it "puts the sandbox install first and marks the shell" do
      FileUtils.mkdir_p(File.join(home, "apps/cart"))
      expect(sandbox.shell("cart").last)
        .to include(sandbox.env).and(include("AETHORIFY_SANDBOX_SHELL" => File.join(home, "apps/cart")))
    end

    it "explains how to create a missing app" do
      expect { sandbox.shell("billing") }
        .to raise_error(described_class::Error, "no sandbox app billing: run bin/sandbox new billing")
    end
  end

  describe "#clean" do
    it "removes the sandbox" do
      FileUtils.mkdir_p(home)
      sandbox.clean
      expect(File).not_to exist(home)
    end
  end
end
