# frozen_string_literal: true

require "aethorify/command_line"
require "aethorify/cli/kit"
require "aethorify/cli/identity"
require "aethorify/cli/presence"
require "aethorify/cli/commands/init"
require "aethorify/support/process_runner"
require "aethorify/gemfile/insert"
require "aethorify/gemfile/rewriter"
require "aethorify/gemfile/maintenance"
require "aethorify/capabilities/automation/lefthook_github_actions/actions/breaking"
require "aethorify/capabilities/automation/lefthook_github_actions/actions/latest"
require "aethorify/capabilities/automation/lefthook_github_actions/actions/rewriter"
require "aethorify/capabilities/automation/lefthook_github_actions/actions/apply"
require "aethorify/gemfile/lockfile_versions"
require "aethorify/cli/commands/upgrade_actions"
require "aethorify/capabilities"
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

  # The palette is the one of a dark 256-color terminal, whatever terminal runs the suite: detecting it
  # would read COLORTERM and ask the real terminal for its background (OSC 11).
  config.before do
    AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: false))
  end
end
