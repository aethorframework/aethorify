# frozen_string_literal: true

require "aethorify/command_line"
require "aethorify/cli/identity"
require "aethorify/cli/presence"
require "aethorify/cli/commands/init"
require "aethorify/support/process_runner"
require "aethorify/standardize/gemfile_insert"
require "aethorify/standardize/gemfile_rewriter"
require "aethorify/standardize/gems_apply"
require "aethorify/standardize/actions_breaking"
require "aethorify/standardize/actions_latest"
require "aethorify/standardize/actions_rewriter"
require "aethorify/standardize/actions_apply"
require "aethorify/standardize/lockfile_versions"
require "aethorify/cli/commands/upgrade_actions"
require "aethorify/standardize/scaffold_gems"
require "aethorify/standardize/contract"
require "fileutils"
require "stringio"
require "tmpdir"

Dir[File.expand_path("support/**/*.rb", __dir__)].each { |path| require path }

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
  config.mock_with :rspec do |c|
    c.verify_partial_doubles = true
  end
  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end
