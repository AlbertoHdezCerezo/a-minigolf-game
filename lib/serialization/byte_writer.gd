class_name ByteWriter
extends RefCounted
## Writes numbers and texts one after another in as few bytes as they need. A [ByteReader] reads
## them back in the same order. ARC-43.
##
## [codeblock]
## var writer := ByteWriter.new()
## writer.whole(-3)
## writer.series([10, 20, 31, 42])
## send(writer.bytes)
## [/codeblock]

## Each byte holds this many values of a number, and one more bit that says whether more follow.
const _VALUES_PER_BYTE: int = 128
## Numbers this far from 0, or further, have no room left for their sign.
const _TOO_FAR: int = 1 << 62

## What is written so far.
var bytes: PackedByteArray = PackedByteArray()


## Writes a whole number: one byte from -64 to 63, and one more each time it gets 128 times larger.
## It must be closer to 0 than 2 to the power of 62.
func whole(number: int) -> void:
	assert(number > -_TOO_FAR and number < _TOO_FAR, "%d is too far from 0." % number)
	# The sign goes in the last bit, so small negative numbers are short too.
	var rest: int = number * 2 if number >= 0 else -number * 2 - 1
	while rest >= _VALUES_PER_BYTE:
		bytes.append(rest % _VALUES_PER_BYTE + _VALUES_PER_BYTE)
		@warning_ignore("integer_division")  # Whole on purpose.
		rest = rest / _VALUES_PER_BYTE
	bytes.append(rest)


## Writes a text, after its length.
func text(words: String) -> void:
	var letters: PackedByteArray = words.to_utf8_buffer()
	whole(letters.size())
	bytes.append_array(letters)


## Writes numbers that change steadily, as the places of something that moves: of each, only how
## much its change differs from the one before. Their count is not written.
func series(numbers: PackedInt64Array) -> void:
	var last: int = 0
	var last_change: int = 0
	for number: int in numbers:
		var change: int = number - last
		whole(change - last_change)
		last = number
		last_change = change
