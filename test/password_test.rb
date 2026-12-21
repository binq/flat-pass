require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require_relative '../main'

class PasswordTest < Minitest::Test
  def lengths(password) = password.send(:word_lengths)

  def test_default_length_and_shape
    1_000.times do
      password = Password.new.to_s
      assert_equal 24, password.length
      assert_match(/\A[A-Z]\d{2,5}(-[a-z]+)+\z/, password)
    end
  end

  def test_to_s_is_stable
    password = Password.new
    assert_equal password.to_s, password.to_s
    assert_equal password.to_s, "#{password}"
  end

  def test_objects_get_different_passwords
    assert_equal 1_000, Array.new(1_000) { Password.new.to_s }.uniq.size
  end

  def test_inspect_hides_the_password
    password = Password.new
    refute_includes password.inspect, password.to_s
  end

  def test_custom_separator_is_used_everywhere
    1_000.times { refute_includes Password.new(separator: '_').to_s, '-' }
  end

  # Checks every valid combination, and that impossible ones are rejected.
  def test_word_lengths_stay_in_range
    (10..40).each do |total|
      (3..12).each do |min|
        (min..12).each do |max|
          next unless max < (total / 3.0).ceil

          possible = (1..total).any? { |k| (k * min + k - 1..k * max + k - 1).cover?(total) }
          options = { password_length: total, word_length: min..max }

          unless possible
            assert_raises(ArgumentError, options.inspect) { Password.new(**options) }
            next
          end

          password = Password.new(**options)
          assert_equal total, password.to_s.length
          20.times do
            words = lengths(password)
            assert words.all? { |n| n.between?(min, max) }, "#{options}: #{words}"
            assert_equal total, words.sum + words.size - 1
          end
        end
      end
    end
  end

  def test_every_letter_is_equally_likely
    count = 260_000
    tally = Password.new.send(:letters, count).chars.tally
    assert_equal ('a'..'z').to_a, tally.keys.sort
    # The old modulo bias was about 8%. Random noise here is about 1%.
    low = ('w'..'z').sum { |c| tally[c] } / 4.0
    assert_in_delta 1.0, low / (count / 26.0), 0.04
  end

  def test_invalid_arguments
    [
      { password_length: 0 },
      { password_length: 20 },
      { separator: '' },
      { separator: '--' },
      { word_length: 2..5 },
      { word_length: 7..3 }
    ].each do |options|
      assert_raises(ArgumentError, options.inspect) { Password.new(**options) }
    end
  end

  def test_only_prints_when_run_directly
    main = File.expand_path('../main.rb', __dir__)
    loaded, = Open3.capture2(RbConfig.ruby, '-e', 'require ARGV[0]', main)
    run, = Open3.capture2(RbConfig.ruby, main)
    assert_empty loaded
    assert_equal 100, run.lines.size
  end
end
