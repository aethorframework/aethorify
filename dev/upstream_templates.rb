# frozen_string_literal: true

require "erb"
require "fileutils"
require "json"
require "net/http"
require "rubygems/package"
require "yaml"

require_relative "../lib/aethorify/apply/ruby_code"

# Maintainer tools of the aethorify checkout (`dev/`): not part of the gem.
module Dev
  # The versions of an app file that the installer of another gem writes (`upstream:` of a file in
  # adapter.yml), as every release of the gem since `since` wrote it: `rails g rspec:install` writes
  # spec/rails_helper.rb from a template of rspec-rails. An app that ran the installer before `init`
  # has that file, and `init` replaces it while the app never changed it. `init` compares them by their
  # code (Aethorify::Apply::RubyCode), so only one version of each code is kept.
  #
  # Fetching them needs the network, so dev/file_history.rb keeps the ones it recorded while the source
  # stays the same, and fetches them again only when asked (`UPSTREAM=refresh`).
  class UpstreamTemplates
    CACHE = "tmp/upstream"
    # The condition of an `if`, `elsif` or `unless` tag of an ERB template.
    CONDITION = /<%-?\s*(?:if|elsif|unless)\s+(.+?)\s*-?%>/

    # Where a file comes from: a template of a gem, the releases since +since+.
    Source = Data.define(:gem_name, :template, :since) do
      class << self
        # @param upstream [Hash] the `upstream:` of a file in adapter.yml, or of a record of file_history.yml
        # @return [Source]
        def from(upstream)
          new(gem_name: upstream.fetch("gem"), template: upstream.fetch("template"), since: upstream.fetch("since"))
        end
      end

      # @return [Hash] as file_history.yml records it, before its versions
      def to_h
        { "gem" => gem_name, "template" => template, "since" => since }
      end

      # @param kept [Hash, nil] what file_history.yml recorded
      # @return [Boolean] whether it recorded the versions of this source
      def recorded?(kept)
        kept&.slice(*to_h.keys) == to_h
      end

      # @param bodies [Array<String>]
      # @return [Hash] the source with its versions, as file_history.yml records it
      def record(bodies)
        to_h.merge("versions" => bodies)
      end

      # @param version [Gem::Version]
      # @return [Boolean]
      def covers?(version)
        version >= Gem::Version.new(since)
      end
    end

    # The releases of a gem on RubyGems, each downloaded once into a cache.
    class Releases
      HOST = "rubygems.org"

      # @param cache [String] a directory
      def initialize(cache)
        @cache = cache
      end

      # @return [Array<Gem::Version>, nil] the releases of the gem, oldest first, prereleases left out; nil
      #   when RubyGems does not answer
      def versions(gem_name)
        get("/api/v1/versions/#{gem_name}.json")&.then { |listed| self.class.releases(JSON.parse(listed)) }
      end

      class << self
        # @param listed [Array<Hash>] the versions RubyGems lists
        # @return [Array<Gem::Version>] the releases, oldest first
        def releases(listed)
          listed.filter_map do |release|
            number, prerelease = release.values_at("number", "prerelease")
            Gem::Version.new(number) unless prerelease
          end.sort
        end
      end

      # @return [String, nil] the file of the release, nil when it has none
      def read(gem_name, version, template)
        unpacked = File.join(@cache, "#{gem_name}-#{version}")
        unpack(unpacked) unless File.directory?(unpacked)
        path = File.join(unpacked, template)
        File.read(path) if File.file?(path)
      end

      private

      def unpack(unpacked)
        Gem::Package.new(download("#{unpacked}.gem")).extract_files(unpacked)
      end

      # @return [String] the path of the package, downloaded
      def download(package)
        name = File.basename(package)
        body = get("/gems/#{name}") or raise("could not download #{name}")
        FileUtils.mkdir_p(@cache)
        File.binwrite(package, body)
        package
      end

      # @return [String, nil] the body of a page of RubyGems, nil when it does not answer with one
      def get(path)
        http.get(path).tap(&:value).body
      rescue Net::HTTPExceptions, SocketError, SystemCallError, Timeout::Error
        nil
      end

      # One connection for every request, opened on the first.
      def http
        @http ||= Net::HTTP.start(HOST, use_ssl: true)
      end
    end

    class << self
      # An ERB template rendered once for each value of its conditions, true or false, since what it
      # writes depends on the app (whether it has Active Record). A rendering that needs anything but its
      # conditions is left out.
      #
      # @param body [String] a template
      # @return [Array<String>] what it writes
      def variants(body)
        return [body] unless body.include?("<%")

        conditions = body.scan(CONDITION).flatten.uniq.sort_by { |condition| -condition.size }
        [true, false]
          .repeated_permutation(conditions.size)
          .filter_map { |values| render(body, conditions.zip(values)) }
      end

      private

      def render(body, values)
        text = values.reduce(body) { |rendered, (condition, value)| rendered.gsub(condition, value.to_s) }
        ERB.new(text, trim_mode: "-").result(Object.new.instance_eval { binding })
      rescue NameError, NoMethodError
        nil
      end
    end

    class << self
      # @param root [String] the checkout
      # @param output [String] its file_history.yml
      # @return [UpstreamTemplates] the versions file_history.yml records, or none to fetch them all again
      #   when `UPSTREAM=refresh`
      def of_checkout(root, output)
        fresh = ENV["UPSTREAM"] == "refresh" || !File.file?(output)
        new(releases: Releases.new(File.join(root, CACHE)), recorded: fresh ? {} : YAML.safe_load_file(output))
      end
    end

    # @param releases [Releases]
    # @param recorded [Hash] file_history.yml as it is, by app path: the versions to keep
    def initialize(releases:, recorded: {})
      @releases = releases
      @recorded = recorded
    end

    # @param path [String] the app path
    # @param upstream [Hash] its `upstream:` in adapter.yml
    # @return [Hash] the source and the versions its installer wrote, as file_history.yml records them: the
    #   ones recorded while the source is the same
    # @raise [RuntimeError] when it has to fetch them and RubyGems does not answer
    def record(path, upstream)
      source = Source.from(upstream)
      kept = @recorded.dig(path, "upstream")
      return kept if source.recorded?(kept)

      source.record(bodies(source) || raise("#{path}: RubyGems did not list #{source.gem_name}"))
    end

    # @param source [Source]
    # @return [Array<String>, nil] the oldest file of each code the installer wrote, oldest release first;
    #   nil when RubyGems does not answer
    def bodies(source)
      versions = @releases.versions(source.gem_name)
      versions
        &.select { |version| source.covers?(version) }
        &.flat_map { |version| of_release(source, version) }
        &.uniq { |body| Aethorify::Apply::RubyCode.of(body) }
    end

    private

    def of_release(source, version)
      body = @releases.read(source.gem_name, version, source.template)
      body ? self.class.variants(body) : []
    end
  end
end
