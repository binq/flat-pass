require 'securerandom'

class Password
  LETTERS = ('a'..'z').to_a.freeze

  attr_reader :password_length
  attr_reader :word_length
  attr_reader :separator

  def initialize(
    password_length: 24,
    word_length: 3..7,
    separator: '-'
  )
    @password_length = password_length
    @word_length = word_length
    @separator = separator

    validate!

    @password = generate_password
  end

  # The same object always returns the same password.
  def to_s = @password

  # Keeps the password out of logs, consoles and error messages.
  def inspect = "#<#{self.class} [FILTERED]>"

  private

  def min = word_length.min
  def max = word_length.max

  def validate!
    raise ArgumentError, "invalid password length: #{password_length}" unless password_length > 0
    raise ArgumentError, "word length range is empty: #{word_length}" if min.nil?
    raise ArgumentError, "separator can only be one character" unless separator.length == 1
    raise ArgumentError, "min has to be greater than 2" unless min > 2

    third = (password_length / 3.0).ceil
    unless max < third
      raise ArgumentError,
        "Max word length (#{max}) has to be less than a third (#{third}) " \
        "of the password length (#{password_length})"
    end

    unless fits?(password_length)
      raise ArgumentError,
        "can't fill #{password_length} characters with words of #{min} to #{max} letters"
    end
  end

  def generate_password =
    word_lengths
      .each_with_index
      .map { |l, i| i.zero? ? first_word(l) : letters(l) }
      .join(separator)

  # A capital and some digits. From 7 characters up there is room for a
  # separator and more letters too, for example "A12-xyz".
  def first_word(l)
    capital = letters(1).upcase
    return capital + digits(l - 1) if l < 7

    capital + digits(2) + separator + letters(l - 4)
  end

  def letters(n) = Array.new(n) { LETTERS[SecureRandom.random_number(26)] }.join

  def digits(n) = Array.new(n) { SecureRandom.random_number(10) }.join

  # Picks each length at random, but only from those that leave a remainder
  # that can still be filled. That way no word falls outside word_length.
  def word_lengths
    remaining = password_length
    lengths = []

    loop do
      options = word_length.select { |n| n == remaining || fits?(remaining - n - 1) }
      lengths << options[SecureRandom.random_number(options.size)]
      return lengths if lengths.last == remaining

      remaining -= lengths.last + 1
    end
  end

  # Can `length` characters be split into words joined by separators?
  # k words need between k * min + (k - 1) and k * max + (k - 1) characters.
  def fits?(length)
    return false if length < min

    words = ((length + 1) / (max + 1.0)).ceil
    words * (min + 1) <= length + 1
  end
end

if __FILE__ == $PROGRAM_NAME
  100.times { |i| puts "%02u: %s" % [i, Password.new] }
end
