# frozen_string_literal: true

# Minimal Rails checkout files for Init request specs.
module InitFixture
  module_function

  def write_minimal_rails(root)
    FileUtils.mkdir_p(File.join(root, "config"))
    write_config(root)
    write_gemfile(root)
    File.write(File.join(root, ".ruby-version"), "4.0.10\n")
    write_rails_dockerfile(root)
  end

  def write_config(root)
    File.write(File.join(root, "config/application.rb"), "module App; class Application; end; end\n")
    File.write(File.join(root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  def write_gemfile(root)
    File.write(File.join(root, "Gemfile"), <<~GEMFILE)
      source "https://rubygems.org"
      gem "rails", "~> 8.0"
      group :development, :test do
        gem "debug"
      end
    GEMFILE
  end

  # The production Dockerfile that `rails new` generates (Ruby version baked into the ARG).
  def write_rails_dockerfile(root)
    File.write(File.join(root, "Dockerfile"), <<~DOCKER)
      # Make sure RUBY_VERSION matches the Ruby version in .ruby-version
      ARG RUBY_VERSION=4.0.10
      FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base
      RUN bundle install
    DOCKER
  end
end
