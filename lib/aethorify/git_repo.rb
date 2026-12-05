# frozen_string_literal: true

require_relative "process_runner"

module Aethorify
  # Thin git wrapper for maintainer bump/release scripts.
  class GitRepo
    # Raised when a git precondition fails or a git command exits non-zero.
    class Error < StandardError
    end

    MAIN_BRANCH = "main"
    REMOTE = "origin"

    def initialize(root:, runner: ProcessRunner)
      @root = File.expand_path(root)
      @runner = runner
    end

    def assert_ready_for_tag(tag)
      assert_git_repo
      assert_on_main
      assert_clean_worktree
      assert_tag_absent(tag)
    end

    def add_commit(paths, message)
      run_git("add", "--", *paths)
      run_git("commit", "-m", message)
    end

    def tag_and_push(tag)
      run_git("tag", "-a", tag, "-m", tag)
      run_git("push", REMOTE, MAIN_BRANCH)
      run_git("push", REMOTE, tag)
    end

    def run_git(*args)
      result = @runner.capture("git", *args, chdir: @root)
      return result.strip_stdout if result.success

      detail = result.failure_detail
      raise Error, "git #{args.join(' ')} failed#{detail.empty? ? '' : ": #{detail}"}"
    end

    private

    def assert_git_repo
      result = @runner.capture("git", "rev-parse", "--is-inside-work-tree", chdir: @root)
      raise Error, "not a git repository: #{@root}" unless result.success && result.stdout.strip == "true"
    end

    def assert_on_main
      branch = run_git("branch", "--show-current")
      return if branch == MAIN_BRANCH

      raise Error, "release requires branch #{MAIN_BRANCH.inspect} (currently #{branch.inspect})"
    end

    def assert_clean_worktree
      status = run_git("status", "--porcelain")
      return if status.empty?

      raise Error, "working tree not clean; commit or stash first\n#{status}"
    end

    def assert_tag_absent(tag)
      local = @runner.capture("git", "rev-parse", "-q", "--verify", "refs/tags/#{tag}", chdir: @root)
      raise Error, "tag #{tag} already exists locally" if local.success

      remote = @runner.capture("git", "ls-remote", "--tags", REMOTE, tag, chdir: @root)
      return unless remote.success && !remote.stdout.strip.empty?

      raise Error, "tag #{tag} already exists on #{REMOTE}"
    end
  end
end
