# frozen_string_literal: true

# Characterization of `init`: the files it leaves in an app, and what it reports, pinned to the
# snapshots in spec/fixtures/init/. A restructure must leave them as they are. After a change meant
# to alter them, rewrite the snapshots and review their diff:
#
#   UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_call_snapshots_spec.rb
RSpec.describe Aethorify::CLI::Commands::Init, "#call" do
  include TmpRoot

  let(:app_root) { File.join(root, "acme", "demo") }
  let(:options) { CommandOptionsHelper.command_options(verbosity: :verbose) }

  # @return [Hash] the files `init` leaves and the lines it reports
  def run_init
    io = StringIO.new
    described_class.new(root: app_root, options: options, io: io).call
    { "files" => InitSnapshot.files_of(app_root), "report" => io.string.lines.map(&:rstrip) }
  end

  before do
    FileUtils.mkdir_p(app_root)
    InitFixture.write_minimal_rails(app_root)
  end

  it "writes the files of the snapshot on a new app" do
    actual = run_init
    expect(actual).to eq(InitSnapshot.expected("new_app", actual))
  end

  it "upgrades an app set up by 0.1.5 as the snapshot shows" do
    InitSnapshot.write_app(app_root, "app_0_1_5")
    actual = run_init
    expect(actual).to eq(InitSnapshot.expected("app_0_1_5", actual))
  end
end
