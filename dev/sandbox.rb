# frozen_string_literal: true

require "fileutils"
require "rbconfig"
require_relative "../lib/aethorify/support/process_runner"
require_relative "../lib/aethorify/version"

# Maintainer tools of the aethorify checkout (`dev/`): not part of the gem.
module Dev
  # Where a {Sandbox} keeps the built gem, the installed gems and the apps.
  SandboxLayout = Data.define(:home) do
    # @return [String]
    def package = File.join(home, "aethorify-#{Aethorify::VERSION}.gem")

    # @return [String]
    def gems = File.join(home, "gems")

    # @return [String]
    def apps = File.join(home, "apps")

    # @return [String]
    def executable = File.join(gems, "bin", "aethorify")

    # @return [String] where the gems built from path dependencies of the Gemfile are packaged
    def dependencies = File.join(home, "dependencies")
  end

  # The gems a Gemfile takes from a local checkout (`gem "name", path: "../dir"`).
  PathGemfile = Data.define(:root) do
    # @param seen [Array<String>] checkouts already listed
    # @return [Array<String>] the absolute directories of the checkouts the Gemfile points to, each
    #   after the checkouts it depends on
    def checkouts(seen = [root])
      declared.flat_map do |checkout|
        next [] if seen.include?(checkout)

        seen << checkout
        [*self.class.new(checkout).checkouts(seen), checkout]
      end
    end

    private

    def declared
      gemfile = File.join(root, "Gemfile")
      return [] unless File.file?(gemfile)

      File.read(gemfile).scan(/^\s*gem\s+["'][^"']+["'].*\bpath:\s*["']([^"']+)["']/).flatten.map do |path|
        File.expand_path(path, root)
      end
    end
  end

  # Builds gems and installs them in a sandbox: the checkout and the gems its Gemfile takes from a local path.
  class SandboxBuild
    # @param layout [SandboxLayout]
    # @param env [Hash{String => String}] the environment that installs in the sandbox gems
    # @param io [IO]
    # @param runner [#capture]
    def initialize(layout:, env:, io:, runner:)
      @layout = layout
      @env = env
      @io = io
      @runner = runner
    end

    # Installs the local path dependencies of the Gemfile, then the gem of the checkout.
    #
    # @param root [String] the checkout
    # @return [void]
    # @raise [Sandbox::Error] when a gem cannot be built or installed
    def call(root)
      PathGemfile.new(root).checkouts.each { |checkout| install_dependency(checkout) }
      install(root, Sandbox::GEMSPEC, @layout.package)
    end

    private

    # @raise [Sandbox::Error] when the checkout has no gemspec
    def install_dependency(checkout)
      gemspec = Dir.glob(File.join(checkout, "*.gemspec")).first
      raise Sandbox::Error, "no gemspec in #{checkout}" unless gemspec

      package = File.join(@layout.dependencies, "#{File.basename(gemspec, '.gemspec')}.gem")
      install(checkout, File.basename(gemspec), package)
    end

    def install(directory, gemspec, package)
      FileUtils.mkdir_p(File.dirname(package))
      say("run", "gem build #{gemspec}")
      gem_command("build", gemspec, "--silent", "--output", package, chdir: directory)
      say("run", "gem install #{File.basename(package)} (#{@layout.gems})")
      gem_command("install", package, "--no-document", "--silent", chdir: directory, env: @env)
    end

    # @raise [Sandbox::Error] when the gem command fails
    def gem_command(*args, chdir:, env: {})
      result = @runner.capture(RbConfig.ruby, "-S", "gem", *args, chdir: chdir, env: env)
      raise Sandbox::Error, "gem #{args.first} failed\n#{result.failure_detail}" unless result.success
    end

    def say(status, message)
      @io.puts(format("%<status>-6s %<message>s", status: status, message: message))
    end
  end

  # Maintainer helper (`bin/sandbox`): builds the gem from the checkout and installs it in a sandbox
  # outside the checkout, apart from the gems of the machine, so a change can be tried the way a
  # user gets it. `aethorify` then runs from that install, in the `apps/` directory of the sandbox.
  #
  # The sandbox lives outside the checkout on purpose: RuboCop skips every file under a `tmp/`
  # directory, so an app created in the checkout's `tmp/` would not be linted like a real one.
  class Sandbox
    # Raised when the gem cannot be built or installed.
    class Error < StandardError
    end

    GEMSPEC = "aethorify.gemspec"

    # Where the gemspec takes its files from: an untracked file there does not ship.
    SHIPPED = %w[lib exe].freeze

    class << self
      # @return [String] `$AETHORIFY_SANDBOX`, or `aethorify/sandbox` in the user cache directory
      def default_home
        ENV.fetch("AETHORIFY_SANDBOX") do
          File.join(ENV.fetch("XDG_CACHE_HOME") { File.join(Dir.home, ".cache") }, "aethorify", "sandbox")
        end
      end
    end

    # @param root [String] the aethorify checkout
    # @param home [String] the sandbox directory
    # @param io [IO]
    # @param runner [#capture, #stream]
    def initialize(root:, home: self.class.default_home, io: $stdout, runner: Aethorify::Support::ProcessRunner)
      @root = File.expand_path(root)
      @layout = SandboxLayout.new(home: File.expand_path(home))
      @io = io
      @runner = runner
    end

    # Builds and installs the gem, then runs `aethorify ARGS` in the apps directory. `new NAME`
    # replaces an app left by an earlier run.
    #
    # @param args [Array<String>] arguments for `aethorify`; none only installs
    # @return [Boolean] whether `aethorify` succeeded (true when it did not run)
    def call(args)
      build
      return true if args.empty?

      replace_app(args)
      @runner.stream(@layout.executable, *args, chdir: apps, env: env) == true
    end

    # Builds the gem from the checkout and installs it in the sandbox, the gems the Gemfile takes
    # from a local path first, so the build works before they are published.
    #
    # @return [void]
    # @raise [Error] when a gem cannot be built or installed
    def build
      warn_untracked
      FileUtils.mkdir_p(apps)
      SandboxBuild.new(layout: @layout, env: env, io: @io, runner: @runner).call(@root)
      say("ok", "aethorify #{Aethorify::VERSION} installed: bin/sandbox new NAME or bin/sandbox shell to use it")
    end

    # {#build} after removing the installed gems, dependencies included (+build --reset+).
    #
    # @return [void]
    def rebuild
      remove(@layout.gems)
      build
    end

    # @return [Hash{String => String}] the variables that make the sandbox install the one that runs
    def env
      gems = @layout.gems
      {
        "GEM_HOME" => gems,
        "GEM_PATH" => [gems, *Gem.path].join(File::PATH_SEPARATOR),
        "PATH" => [File.join(gems, "bin"), ENV.fetch("PATH", "")].join(File::PATH_SEPARATOR),
      }
    end

    # @return [String] where the apps are created
    def apps = @layout.apps

    # The directory and environment of a shell inside a sandbox app.
    #
    # @param name [String, nil] the app; nil for the apps directory
    # @return [Array(String, Hash{String => String})] the directory and the environment
    # @raise [Error] when the app does not exist
    def shell(name = nil)
      directory = name ? File.join(apps, name) : apps
      raise Error, "no sandbox app #{name}: run bin/sandbox new #{name}" unless File.directory?(directory)

      [directory, env.merge("AETHORIFY_SANDBOX_SHELL" => directory)]
    end

    # Removes the apps; the installed gems stay.
    #
    # @return [void]
    def reset
      remove(apps)
    end

    # Removes the whole sandbox, installed gems included.
    #
    # @return [void]
    def clean
      remove(@layout.home)
    end

    private

    def warn_untracked
      result = @runner.capture("git", "ls-files", "--others", "--exclude-standard", "--", *SHIPPED, chdir: @root)
      result.successful_stdout.lines(chomp: true).each { |path| say("warn", "#{path} is untracked: it does not ship") }
    end

    def replace_app(args)
      command, name = args
      target = File.join(apps, name.to_s)
      return unless command == "new" && name && File.exist?(target)

      remove(target)
    end

    def remove(path)
      FileUtils.rm_rf(path)
      say("remove", path)
    end

    # @raise [Error] when the gem command fails
    def gem_command(*args, chdir:, env: {})
      result = @runner.capture(RbConfig.ruby, "-S", "gem", *args, chdir: chdir, env: env)
      raise Error, "gem #{args.first} failed\n#{result.failure_detail}" unless result.success
    end

    def say(status, message)
      @io.puts(format("%<status>-6s %<message>s", status: status, message: message))
    end
  end
end
