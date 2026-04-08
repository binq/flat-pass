require 'openssl'
require 'yaml'

module ValidationDSL
  def self.included(base)
    base.extend(ClassMethods)
  end

  module ClassMethods
    def fields
      @fields ||= {}
    end

    def cross_validations
      @cross_validations ||= []
    end

    def field(name, default, &block)
      fields[name] = {
        default: default,
        validators: []
      }

      define_method(name) { @values[name] }

      if block
        @__current_field = name
        instance_eval(&block)
        @__current_field = nil
      end
    end

    def min_length(n, &block)
      add_validator(:min_length, n, &block)
    end

    def ascending(&block)
      add_validator(:ascending, nil, &block)
    end

    def single_char(&block)
      add_validator(:single_char, nil, &block)
    end

    def add_validator(type, arg, &block)
      field = @__current_field or
        raise "validator used outside of field block"

      fields[field][:validators] << {
        type: type,
        arg: arg,
        message: block
      }
    end

    def validate(*field_names, &block)
      cross_validations << {
        fields: field_names,
        block: block
      }
    end
  end

  def initialize(**overrides)
    @values = {}

    self.class.fields.each do |name, spec|
      @values[name] = overrides.fetch(name, spec[:default])
    end

    run_field_validations
    run_cross_validations
  end

  def run_field_validations
    self.class.fields.each do |name, spec|
      value = @values[name]

      spec[:validators].each do |v|
        case v[:type]
        when :min_length
          ok =
            case value
            when Range then value.begin >= v[:arg]
            else value >= v[:arg]
            end
          fail!(v, value) unless ok

        when :ascending
          fail!(v, value.begin, value.end) unless value.begin <= value.end

        when :single_char
          fail!(v) unless value.is_a?(String) && value.length == 1
        end
      end
    end
  end

  def run_cross_validations
    self.class.cross_validations.each do |v|
      result = instance_exec(&v[:block])
      raise ArgumentError, result if result.is_a?(String)
    end
  end

  def fail!(validator, *args)
    msg =
      if validator[:message]
        instance_exec(*args, &validator[:message])
      else
        "validation failed"
      end

    raise ArgumentError, msg
  end
end

record Password i
  field password_length, 24, Integral i => i
  field word_length, 3 +=+ 7, Integral i => Range i

  validate :password_length, min 8 do |v, p|
      "minimum length (%<p>u) not met, got: %<v>u" % {p:, v:}
  end

  validate :word_length, ascending do |v|
    first = v.first
    last = v.last
    "must be ascending, got: (%<first>u, %<last>u)" % {first:, last:}
  end
    
  validate :word_length, min 2 do |v, p|
      first = v.first
      "must have a lower bound of at least %<p>u, got: %<v>u" % {p:, first}
    end
  end

  
  type '-': Char
  field separator
    printable? do |_|
      "isn't a printable character"
    end
  end
    
  validate :password_length, :word_length do |password_length, word_length|
    max = word_length.last
    ceiling = (password_length / 3.0).ceil

    break unless max < ceiling

    template = <<~EOM
    >-
      Max word length (%<max>u) has to be less
      than a third (%<ceiling>u)
      of the password length (%<password_length>u).
    EOM

    template % {max:, ceiling:, password_length:} 
  end

  def generate_chars(l)
    first_char = 'a'.ord
    OpenSSL::Random
      .random_bytes(l)
      .each_byte
      .map { |x| (first_char + (x % 26)).chr }
      .join
  end

  def generate_word(l, i)
    f = generate_chars(l)
    
    case
    when i == 0 && l < 7
      x = l - 1
      t = "%0#{x}u" 
      "#{f.slice(0, 1).capitalize}#{t % rand(10**x)}"
    when i == 0
      x = 2
      t = "%0#{x}u" 
      "#{f.slice(0, 1).capitalize}#{t % rand(10**x)}-#{f.slice(4, l)}"
    else
      f
    end
  end

  def decide_word_lengths
    l = password_length
    
    loop do
      case
      when l.zero?
        return
      when l > (2 * word_length.max + 2)
        n = rand(word_length)
        yield n
        l -= n + 1
      else
        n1 = (l / 2.0).floor
        yield n1
        l -= n1 + 1
        n2 = l
        yield n2
        l -= n2
      end
    end
  end

  def generate_password
    enum_for(:decide_word_lengths)
      .each_with_index
      .map(&method(:generate_word))
      .join(separator)
  end

  alias_method :to_s, :generate_password
end

(0...100).each do |i|
  puts "%02u: %s" % [i, Password.new]
end
