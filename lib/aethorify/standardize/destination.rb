# frozen_string_literal: true

require "fileutils"

require_relative "path_outcome"

module Aethorify
  module Standardize
    # Resolves a managed relative path under an app checkout; rejects escapes.
    class Destination
      attr_reader :root, :relative_path, :absolute_path, :error

      class << self
        # @param root [String]
        # @param relative_path [String]
        # @return [Destination]
        def parse(root, relative_path)
          new(root, relative_path)
        end
      end

      # @param root [String]
      # @param relative_path [String]
      def initialize(root, relative_path)
        @root = File.expand_path(root)
        @relative_path = relative_path.to_s
        @error = classify_error
        @absolute_path = @error ? nil : File.expand_path(File.join(@root, @relative_path))
      end

      # @return [Boolean]
      def valid?
        !error
      end

      # @return [Symbol]
      def existing_kind
        return :missing unless present?

        stat = File.lstat(absolute_path)
        return :symlink if stat.symlink?
        return :directory if stat.directory?

        :file
      end

      # @return [Boolean]
      def nonempty_directory?
        existing_kind == :directory && !Dir.empty?(absolute_path)
      end

      # @param body [String]
      # @return [Boolean]
      def same_file?(body)
        existing_kind == :file && File.read(absolute_path) == body
      end

      # @param target [String]
      # @return [Boolean]
      def same_symlink?(target)
        existing_kind == :symlink && File.readlink(absolute_path) == target
      end

      # @param body [String]
      # @return [void]
      def write_file(body)
        replace_leaf
        File.write(absolute_path, body)
      end

      # @param target [String]
      # @return [void]
      def write_symlink(target)
        replace_leaf
        FileUtils.ln_s(target, absolute_path)
      end

      # @return [void]
      def ensure_directory
        return if existing_kind == :directory

        replace_leaf
        FileUtils.mkdir_p(absolute_path)
      end

      # @return [PathOutcome]
      def failure_outcome
        PathOutcome.blocked(relative_path, :failed, error)
      end

      private

      def present?
        return false unless absolute_path

        File.symlink?(absolute_path) || File.exist?(absolute_path)
      end

      def classify_error
        return :invalid_path if relative_path.empty?
        return :invalid_path if Pathname.new(relative_path).absolute?

        :path_escape unless inside_root?
      end

      def inside_root?
        candidate = File.expand_path(File.join(root, relative_path))
        prefix = root.end_with?("/") ? root : "#{root}/"
        candidate == root || candidate.start_with?(prefix)
      end

      def replace_leaf
        FileUtils.mkdir_p(File.dirname(absolute_path))
        case existing_kind
        when :missing then nil
        when :directory then Dir.rmdir(absolute_path)
        else FileUtils.rm_f(absolute_path)
        end
      end
    end
  end
end
