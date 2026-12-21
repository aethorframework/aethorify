# frozen_string_literal: true

# The script/helpers/container_rspec.sh that #apply writes, with the real compose_app.sh and a docker that
# answers for the running containers of a Compose service named like the app, each mounting the directory
# the example gives it.
RSpec.describe Aethorify::Capabilities::Container::Docker::Adapter, "#apply" do
  include TmpRoot

  let(:calls) { File.join(root, "docker_calls") }
  let(:messages) { File.join(root, "messages") }

  before do
    context = Aethorify::Apply::Context.new(root: root, vars: { "app_alias" => "cart", "workspace_name" => "acme" })
    described_class.new(context).apply
  end

  # @param mounts [Hash{String => String}] the directory each running container mounts, by container id
  def docker_double(mounts)
    path = File.join(root, "bin/docker")
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, docker_script(mounts.keys, mounts.map { |id, dir| "#{id}) echo \"#{dir}\" ;;" }))
    FileUtils.chmod(0o755, path)
  end

  # @param ids [Array<String>] the running containers, as `docker ps -q` lists them
  # @param inspected [Array<String>] the `case` branch of each container for `docker inspect`
  def docker_script(ids, inspected)
    <<~SH
      #!/usr/bin/env bash
      echo "$@" >> "#{calls}"
      case "$1" in
        ps) printf '%s\\n' #{ids.join(' ')} ;;
        inspect)
          case "${@: -1}" in
            #{inspected.join("\n      ")}
          esac ;;
        exec) [[ "$3" == printenv ]] && echo "postgres://db/cart_development" ;;
      esac
      exit 0
    SH
  end

  # @return [Array<String>] the docker calls, and what the script said on stderr
  def run_script(mounts)
    docker_double(mounts)
    env = { "PATH" => "#{root}/bin:#{ENV.fetch('PATH')}", "SKIP_DB_PREPARE" => "1", "DATABASE_URL" => nil }
    system(
      env,
      "bash",
      File.join(root, "script/helpers/container_rspec.sh"),
      "spec/a_spec.rb",
      out: File::NULL,
      err: messages,
    )
    [File.read(calls), File.read(messages)]
  end

  it "runs the specs in the service when it mounts this checkout" do
    expect(run_script("abc123def456" => root).first).to include("abc123def456 bundle exec rspec spec/a_spec.rb")
  end

  it "runs them in the container that mounts this checkout when another clone's is listed first" do
    mounts = { "foreign000000" => Dir.mktmpdir, "abc123def456" => root }
    expect(run_script(mounts).first).to include("abc123def456 bundle exec rspec spec/a_spec.rb")
  end

  it "does not run them in a service that mounts another clone of the app" do
    expect(run_script("abc123def456" => Dir.mktmpdir).first).not_to include("bundle exec rspec")
  end

  it "says the service does not mount this checkout" do
    expect(run_script("abc123def456" => Dir.mktmpdir).last).to include("does not mount")
  end

  it "skips with the notice it gives when there is no service" do
    expect(run_script("abc123def456" => Dir.mktmpdir).last).to include("Skipping RSpec: no running Compose service")
  end
end
