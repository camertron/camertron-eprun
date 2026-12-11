# encoding: utf-8

# Copyright 2010-2013 Ayumu Nojima (野島 歩) and Martin J. Dürst (duerst@it.aoyama.ac.jp)
# available under the same licence as Ruby itself
# (see http://www.ruby-lang.org/en/LICENSE.txt)

require "test/unit"
require "eprun"

class TestVersions < Test::Unit::TestCase
  def test_normalize
    assert_equal Eprun.normalize("abc"), "abc"
  end

  def test_normalized
    assert Eprun.normalized?("abc")
  end

  def test_normalizer_type
    assert_equal Eprun.normalizer.class, Eprun::Normalizer
  end

  def test_normalizer_contains_current_version
    assert_equal Eprun.normalizer.version.bare_string, Eprun::UcdVersion.latest.bare_string
  end
end
