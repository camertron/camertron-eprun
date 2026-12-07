# encoding: utf-8

require "test/unit"
require "eprun"

class TestCurrentVersion < Test::Unit::TestCase
  def test_defaults_to_latest_in_a_thread_that_did_not_load_eprun
    version = in_thread_without_version { Eprun.current_version }

    assert_equal Eprun::UcdVersion.latest, version
  end

  def test_normalizes_in_a_thread_that_did_not_load_eprun
    normalized = in_thread_without_version { Eprun.normalize("é", :nfc) }

    assert_equal "é", normalized
  end

  def test_defaults_to_latest_in_a_fiber_without_storage
    version = Fiber.new(storage: {}) { Eprun.current_version }.resume

    assert_equal Eprun::UcdVersion.latest, version
  end

  def test_with_version_restores_the_default_in_a_thread_that_did_not_load_eprun
    versions = in_thread_without_version do
      inside = Eprun.with_version(Eprun::UCD_VERSIONS.last) { Eprun.current_version }
      [inside, Eprun.current_version]
    end

    assert_equal [Eprun::UcdVersion.get(Eprun::UCD_VERSIONS.last), Eprun::UcdVersion.latest], versions
  end

  def test_an_explicit_version_still_wins
    version = in_thread_without_version do
      Eprun.current_version = Eprun::UCD_VERSIONS.last
      Eprun.current_version
    end

    assert_equal Eprun::UcdVersion.get(Eprun::UCD_VERSIONS.last), version
  end

  private

  # A thread created by one that never required eprun, as in Puma's pool when eprun loads lazily.
  def in_thread_without_version(&block)
    Thread.new do
      Fiber[:__eprun_current_version__] = nil
      block.call
    end.value
  end
end
