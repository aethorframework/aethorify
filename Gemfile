# frozen_string_literal: true

source "https://rubygems.org"

ruby file: ".ruby-version"

gemspec

group :development do
  gem "bundler-audit", "~> 0.9"
  gem "lefthook", "~> 2.3"
  gem "rubocop", "~> 1.93"
  gem "rubocop-performance", "~> 1.27"
  gem "rubocop-rails", "~> 2.38"
  gem "rubocop-rake", "~> 0.7"
  gem "rubocop-rspec", "~> 3.11"
  gem "rubocop-rspec_rails", "~> 2.33"
  gem "rubocop-shopify", "~> 3.1"
  gem "rubocop-thread_safety", "~> 0.8"
end

group :development, :test do
  gem "rake", "~> 13.4"
  gem "reek", "~> 6.6"
  gem "rspec", "~> 3.13"
end

# The runtime classes (Aethorify::Operation, JsonApi, Blueprint, ...) are specified inside a small
# Rails app (spec/runtime_helper.rb), as an app that has the gem runs them.
group :test do
  gem "rails", "~> 8.1"
  gem "rspec-rails", "~> 8.1"
  gem "sqlite3", "~> 2.10"
end
