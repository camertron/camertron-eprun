# encoding: utf-8

# Copyright 2010-2013 Ayumu Nojima (野島 歩) and Martin J. Dürst (duerst@it.aoyama.ac.jp)
# available under the same licence as Ruby itself
# (see http://www.ruby-lang.org/en/LICENSE.txt)

require "test/unit"
require "eprun"

NormTest = Struct.new(:source, :NFC, :NFD, :NFKC, :NFKD, :line)

class TestNormalize < Test::Unit::TestCase
  # if true, generation of explicit error messages is switched on
  # false is about two times faster than true
  @@debug = false

  def self.read_tests(ucd_version)
    test_cache[ucd_version.string] ||= IO.readlines(ucd_version.normalization_test_path)
      .each_with_index.collect { |linedata, linenumber| [linedata, linenumber] }
      .reject { |line| line[0] =~ /^[\#@]/ }
      .collect do |line|
        NormTest.new(
          *(line[0].to_s.split(';').take(5).collect do |code_string|
            code_string.split(/\s/).collect { |cp| cp.to_i(16) }.pack('U*')
          end + [line[1] + 1])
        )
    end
  end

  def self.test_cache
    @test_cache ||= {}
  end

  def to_codepoints(string) # this could be defined as a refinement on String
    string.codepoints.collect { |cp| cp.to_s(16).upcase.rjust(4, '0') }.join(" ")
  end

  def self.generate_test_normalize(target, normalization, source, prechecked, normalizer)
    tests = read_tests(normalizer.version)

    define_method "test_normalize_#{normalizer.version.underscored_string}_to_#{target}_from_#{source}_with_#{normalization}" do
      tests.each do |test|
        if !prechecked || test[source] == test[prechecked]
          expected = test[target]
          actual = normalizer.normalize(test[source], normalization)

          if @@debug
            assert_equal(
              expected, actual,
              "#{to_codepoints(expected)} expected but was #{to_codepoints(actual)} on line #{test[:line]} (#{normalization}) for UCD #{normalizer.version.string}"
            )
          else
            assert_equal(expected, actual)
          end
        end
      end
    end
  end

  def self.ucd_versions
    Array(ENV.fetch("UCD_VERSION", Eprun::UCD_VERSIONS))
  end

  ucd_versions.each do |ucd_version|
    normalizer = Eprun::Normalizer.get(ucd_version)

    # source; NFC; NFD; NFKC; NFKD
    #
    #    NFC
    #      :NFC ==  toNFC(:source) ==  toNFC(:NFC) ==  toNFC(:NFD)
    generate_test_normalize :NFC, :nfc, :source, nil, normalizer
    generate_test_normalize :NFC, :nfc, :NFC, :source, normalizer
    generate_test_normalize :NFC, :nfc, :NFD, :source, normalizer
    #      :NFKC ==  toNFC(:NFKC) ==  toNFC(:NFKD)
    generate_test_normalize :NFKC, :nfc, :NFKC, nil, normalizer
    generate_test_normalize :NFKC, :nfc, :NFKD, :NFKC, normalizer
    #
    #    NFD
    #      :NFD ==  toNFD(:source) ==  toNFD(:NFC) ==  toNFD(:NFD)
    generate_test_normalize :NFD, :nfd, :source, nil, normalizer
    generate_test_normalize :NFD, :nfd, :NFC, :source, normalizer
    generate_test_normalize :NFD, :nfd, :NFD, :source, normalizer
    #      :NFKD ==  toNFD(:NFKC) ==  toNFD(:NFKD)
    generate_test_normalize :NFKD, :nfd, :NFKC, nil, normalizer
    generate_test_normalize :NFKD, :nfd, :NFKD, :NFKC, normalizer
    #
    #    NFKC
    #      :NFKC == toNFKC(:source) == toNFKC(:NFC) == toNFKC(:NFD) == toNFKC(:NFKC) == toNFKC(:NFKD)
    generate_test_normalize :NFKC, :nfkc, :source, nil, normalizer
    generate_test_normalize :NFKC, :nfkc, :NFC, :source, normalizer
    generate_test_normalize :NFKC, :nfkc, :NFD, :source, normalizer
    generate_test_normalize :NFKC, :nfkc, :NFKC, :NFC, normalizer
    generate_test_normalize :NFKC, :nfkc, :NFKD, :NFD, normalizer
    #
    #    NFKD
    #      :NFKD == toNFKD(:source) == toNFKD(:NFC) == toNFKD(:NFD) == toNFKD(:NFKC) == toNFKD(:NFKD)
    generate_test_normalize :NFKD, :nfkd, :source, nil, normalizer
    generate_test_normalize :NFKD, :nfkd, :NFC, :source, normalizer
    generate_test_normalize :NFKD, :nfkd, :NFD, :source, normalizer
    generate_test_normalize :NFKD, :nfkd, :NFKC, :NFC, normalizer
    generate_test_normalize :NFKD, :nfkd, :NFKD, :NFD, normalizer
  end

  def self.generate_test_check_true(source, normalization, normalizer)
    tests = read_tests(normalizer.version)

    define_method "test_check_true_#{normalizer.version.underscored_string}_#{source}_as_#{normalization}" do
      tests.each do |test|
        actual = normalizer.normalized?(test[source], normalization)

        if @@debug
          assert_equal(
            true, actual,
            "#{to_codepoints(test[source])} should check as #{normalization} but does not on line #{test[:line]} for UCD #{normalizer.version.string}"
          )
        else
          assert_equal(true, actual)
        end
      end
    end
  end

  def self.generate_test_check_false(source, compare, normalization, normalizer)
    tests = read_tests(normalizer.version)

    define_method "test_check_false_#{normalizer.version.underscored_string}_#{source}_as_#{normalization}" do
      tests.each do |test|
        if test[source] != test[compare]
          actual = normalizer.normalized?(test[source], normalization)

          if @@debug
            assert_equal(
              false, actual,
              "#{to_codepoints(test[source])} should not check as #{normalization} but does on line #{test[:line]} for UCD #{normalizer.version.string}"
            )
          else
            assert_equal(false, actual)
          end
        end
      end
    end
  end

  ucd_versions.each do |ucd_version|
    normalizer = Eprun::Normalizer.get(ucd_version)

    generate_test_check_true :NFC, :nfc, normalizer
    generate_test_check_true :NFD, :nfd, normalizer
    generate_test_check_true :NFKC, :nfc, normalizer
    generate_test_check_true :NFKC, :nfkc, normalizer
    generate_test_check_true :NFKD, :nfd, normalizer
    generate_test_check_true :NFKD, :nfkd, normalizer

    generate_test_check_false :source, :NFD, :nfd, normalizer
    generate_test_check_false :NFC, :NFD, :nfd, normalizer
    generate_test_check_false :NFKC, :NFKD, :nfd, normalizer
    generate_test_check_false :source, :NFC, :nfc, normalizer
    generate_test_check_false :NFD, :NFC, :nfc, normalizer
    generate_test_check_false :NFKD, :NFKC, :nfc, normalizer
    generate_test_check_false :source, :NFKD, :nfkd, normalizer
    generate_test_check_false :NFC, :NFKD, :nfkd, normalizer
    generate_test_check_false :NFD, :NFKD, :nfkd, normalizer
    generate_test_check_false :NFKC, :NFKD, :nfkd, normalizer
    generate_test_check_false :source, :NFKC, :nfkc, normalizer
    generate_test_check_false :NFC, :NFKC, :nfkc, normalizer
    generate_test_check_false :NFD, :NFKC, :nfkc, normalizer
    generate_test_check_false :NFKD, :NFKC, :nfkc, normalizer
  end

  def utf8(str)
    str.split("\\u")[1..-1].map { |s| s.to_i(16) }.pack("U*")
  end

  def test_singleton_with_accents
    assert_equal utf8('\u0136'), Eprun.normalize(utf8('\u212A\u0327'), :nfc)
  end

  def test_partial_jamo_compose
    assert_equal utf8('\uAC01'), Eprun.normalize(utf8('\uAC00\u11A8'), :nfc)
  end

  def test_partial_jamo_decompose
    assert_equal utf8('\u1100\u1161\u11A8'), Eprun.normalize(utf8('\uAC00\u11A8'), :nfd)
  end

  def test_hangul_plus_accents
    assert_equal utf8('\uAC00\u0323\u0300'), Eprun.normalize(utf8('\uAC00\u0300\u0323'), :nfc)
    assert_equal utf8('\uAC00\u0323\u0300'), Eprun.normalize(utf8('\u1100\u1161\u0300\u0323'), :nfc)
    assert_equal utf8('\u1100\u1161\u0323\u0300'), Eprun.normalize(utf8('\uAC00\u0300\u0323'), :nfd)
    assert_equal utf8('\u1100\u1161\u0323\u0300'), Eprun.normalize(utf8('\u1100\u1161\u0300\u0323'), :nfd)
  end

  def test_combining_sequences_ordered_together
    # The following example comes from the Unicode collation tests. In this example,
    # the 0F81 decomposes into 0F71 0F80, which have combining classes of 129 and 130
    # respectively. The 0591 that comes logically earlier in the codepoint sequence
    # has a combining class of 220. Because Ruby's NFD normalization algorithm decomposes
    # subsections of the string rather than the entire string at once, earlier
    # implementations processed 0FB2 and 0591 in isolation, which generated a string
    # with combining classes 0 220 129 130 0, which is not the correct canonical order;
    # 0591 (combining class of 220) should be ordered after 0F80 (combining class of
    # 130). This test ensures correct ordering is observed for such cases.
    a = "\u0FB2\u0591\u0F81\u0061"
    assert_equal("\u0FB2\u0F71\u0F80\u0591\u0061", Eprun.normalize(a, :nfd))

    # This tests that the logic above holds when the sequence starts with a decomposition
    # starter. 00C0 decomposes to 0041 0300 and 0F81 decomposes to 0F71 0F80, all of
    # which have combining classes > 0 and must be ordered with 0591.
    a = "\u00C0\u0591\u0F81"
    assert_equal("\u0041\u0F71\u0F80\u0591\u0300", Eprun.normalize(a, :nfd))
  end
end
