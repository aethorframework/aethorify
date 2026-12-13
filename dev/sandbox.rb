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
      install
      return true if args.empty?

      replace_app(args)
      @runner.stream(@layout.executable, *args, chdir: apps, env: env) == true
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

    # @return [void]
    def clean
      home = @layout.home
      FileUtils.rm_rf(home)
      say("remove", home)
    end

    private

    def install
      warn_untracked
      FileUtils.mkdir_p(apps)
      build
      say("run", "gem install (#{@layout.gems})")
      gem_command("install", @layout.package, "--no-document", "--silent", env: env)
    end

    def build
      package = @layout.package
      say("run", "gem build #{File.basename(package)}")
      gem_command("build", GEMSPEC, "--silent", "--output", package)
    end

    def warn_untracked
      result = @runner.capture("git", "ls-files", "--others", "--exclude-standard", "--", *SHIPPED, chdir: @root)
      result.successful_stdout.lines(chomp: true).each { |path| say("warn", "#{path} is untracked: it does not ship") }
    end

    def replace_app(args)
      command, name = args
      target = File.join(apps, name.to_s)
      return unless command == "new" && name && File.exist?(target)

      FileUtils.rm_rf(target)
      say("remove", target)
    end

    # @raise [Error] when the gem command fails
    def gem_command(*args, env: {})
      result = @runner.capture(RbConfig.ruby, "-S", "gem", *args, chdir: @root, env: env)
      raise Error, "gem #{args.first} failed\n#{result.failure_detail}" unless result.success
    end

    def say(status, message)
      @io.puts(format("%<status>-6s %<message>s", status: status, message: message))
    end
  end
end
