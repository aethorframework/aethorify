# frozen_string_literal: true

require "digest"
require "yaml"

# Snapshots of what `init` leaves in an app (spec/fixtures/init/), for the characterization spec.
module InitSnapshot
  FIXTURES = File.expand_path("../fixtures/init", __dir__)

  module_function

  # @param app [String] the app directory
  # @return [Hash] every file of the app: its SHA-256, and whether it is executable
  def files_of(app)
    Dir.glob("**/*", File::FNM_DOTMATCH, base: app).sort.filter_map do |path|
      full = File.join(app, path)
      next unless File.file?(full)

      [path, { "sha256" => Digest::SHA256.file(full).hexdigest, "executable" => File.executable?(full) }]
    end.to_h
  end

  # Writes the files of a packed app (`<name>.yml`, path => body and executable) into +app+.
  #
  # @param app [String]
  # @param name [String]
  # @return [void]
  def write_app(app, name)
    YAML.safe_load_file(File.join(FIXTURES, "#{name}.yml")).each do |path, file|
      full = File.join(app, path)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, file.fetch("body"))
      FileUtils.chmod(0o755, full) if file.fetch("executable")
    end
  end

  # The stored snapshot; with UPDATE_SNAPSHOTS set, +actual+ replaces it first.
  #
  # @param name [String]
  # @param actual [Hash]
  # @return [Hash]
  def expected(name, actual)
    path = File.join(FIXTURES, "#{name}.snapshot.yml")
    File.write(path, actual.to_yaml) if ENV["UPDATE_SNAPSHOTS"]
    YAML.safe_load_file(path)
  end
end
