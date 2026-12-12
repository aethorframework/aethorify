# frozen_string_literal: true

# Builds Gemfile / Gemfile.lock trees and ProcessRunner capture stubs for gem specs.
module GemsFixture
  module_function

  def write(root, gemfile: default_gemfile, lockfile: default_lockfile)
    FileUtils.mkdir_p(root)
    File.write(File.join(root, "Gemfile"), gemfile)
    File.write(File.join(root, "Gemfile.lock"), lockfile)
  end

  def default_gemfile
    <<~GEMFILE
      source "https://rubygems.org"
      gem "rails", "~> 7.1"
      gem "puma", "6.4.0"
    GEMFILE
  end

  def default_lockfile
    <<~LOCKFILE
      GEM
        remote: https://rubygems.org/
        specs:
          puma (6.6.0)
          rails (8.0.2)

      PLATFORMS
        ruby

      DEPENDENCIES
        puma
        rails

      BUNDLED WITH
         2.5.22
    LOCKFILE
  end

  def successful_capture(stdout: "", stderr: "")
    Aethorify::Support::ProcessRunner::CaptureResult.new(success: true, stdout:, stderr:)
  end

  def failed_capture(stdout: "", stderr: "")
    Aethorify::Support::ProcessRunner::CaptureResult.new(success: false, stdout:, stderr:)
  end
end
