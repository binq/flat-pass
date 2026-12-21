# flat-pass

Generates random passwords that are easy to read and type, such as
`A12-xyzab-qwertyu-mnbvcx`.

Each password starts with a capital letter and digits, followed by lowercase
words. All randomness comes from Ruby's `SecureRandom`.

## Run

```sh
ruby main.rb
```

This prints 100 passwords.

## Use it in code

```ruby
require_relative 'main'

password = Password.new(password_length: 24, word_length: 3..7, separator: '-')
password.to_s
```

One object holds one password. Call `Password.new` again for another.
Settings that can't work raise an `ArgumentError`.

## Test

```sh
ruby test/password_test.rb
```
