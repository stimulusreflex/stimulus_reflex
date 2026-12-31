# frozen_string_literal: true

require_relative "test_helper"
require "active_support/test_case"
require "mocha/minitest"
require "stimulus_reflex/installer"
require "stringio"
require "tmpdir"

class StimulusReflex::InstallerTest < ActiveSupport::TestCase
  test "keeps the detected JavaScript directory at EOF" do
    with_installer("") do |installer|
      FileUtils.mkdir_p("app/frontend")

      assert_equal "app/frontend", installer.entrypoint
      assert_equal "app/frontend", installer.installer_entrypoint_path.read
    end
  end

  test "accepts the detected bundler when input ends after a custom path" do
    with_installer("app/custom\n") do |installer|
      FileUtils.mkdir_p("config")
      FileUtils.touch("config/importmap.rb")

      assert_equal "app/custom", installer.entrypoint
      assert_equal "importmap", installer.bundler
      assert_equal "importmap", installer.installer_bundler_path.read
    end
  end

  test "still lets the user reject the detected bundler" do
    with_installer("\nN\n") do |installer|
      File.write("package.json", '{"dependencies":{"esbuild":"*"}}')

      assert_equal "app/javascript", installer.entrypoint
      assert_raises(SystemExit) { installer.bundler }
      refute installer.installer_bundler_path.exist?
    end
  end

  private

  def with_installer(input)
    original_stdin = $stdin
    $stdin = StringIO.new(input)
    Rails.stubs(:env).returns("development".inquiry)
    Dir.mktmpdir do |dir|
      Rails.stubs(:root).returns(Pathname.new(dir))
      Dir.chdir(dir) do
        # Isolate the installer's memoized paths and choices between runs.
        capture_io { yield Class.new(StimulusReflex::Installer) }
      end
    end
  ensure
    $stdin = original_stdin
  end
end
