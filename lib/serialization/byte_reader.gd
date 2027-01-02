class_name ByteReader
extends RefCounted
## Reads what a [ByteWriter] wrote, in the same order. The bytes may come from anywhere, so each
## reading says what it may find. After the first fault every number is 0 and every text empty:
## whoever reads goes on to its end, and looks at [member fault] once. ARC-43.

## The most bytes of one number: more would not fit it.
const _MAX_NUMBER_BYTES: int = 9
const _BITS_PER_BYTE: int = 7
const _MORE_FOLLOW: int = 128

## Why the bytes are refused; empty while nothing is wrong.
var fault: String = ""

var _bytes: PackedByteArray
var _next: int = 0


func _init(bytes: PackedByteArray) -> void:
	_bytes = bytes


## Reads a whole number from [param least] to [param most].
func whole(least: int, most: int) -> int:
	var number: int = _any_whole()
	if not fault.is_empty():
		return 0
	if number < least or number > most:
		fault = "%d is not from %d to %d." % [number, least, most]
		return 0
	return number


## Reads how many things follow, at most [param most]. Each takes a byte or more, so a count larger
## than what is left is refused before room is made for it.
func count(most: int) -> int:
	var number: int = whole(0, most)
	if number > _bytes.size() - _next:
		fault = "It ends before the %d things it should hold." % number
		return 0
	return number


## Reads a text of at most [param most] bytes.
func text(most: int) -> String:
	var length: int = count(most)
	var words: String = _bytes.slice(_next, _next + length).get_string_from_utf8()
	_next += length
	return words


## Reads [param size] numbers, each from [param least] to [param most], written as a series. After
## a fault there are none.
func series(size: int, least: int, most: int) -> PackedInt64Array:
	var numbers := PackedInt64Array()
	var last: int = 0
	var change: int = 0
	for index: int in size:
		change += _any_whole()
		last += change
		if fault.is_empty() and (last < least or last > most):
			fault = "%d is not from %d to %d." % [last, least, most]
		if not fault.is_empty():
			return PackedInt64Array()
		numbers.append(last)
	return numbers


## Whether everything was read.
func is_at_end() -> bool:
	return _next == _bytes.size()


func _any_whole() -> int:
	if not fault.is_empty():
		return 0
	var rest: int = 0
	for index: int in _MAX_NUMBER_BYTES:
		if is_at_end():
			fault = "It ends in the middle."
			return 0
		var byte: int = _bytes[_next]
		_next += 1
		rest |= (byte % _MORE_FOLLOW) << (index * _BITS_PER_BYTE)
		if byte < _MORE_FOLLOW:
			# The sign is in the last bit.
			return rest >> 1 if rest % 2 == 0 else -(rest >> 1) - 1
	fault = "A number is too long."
	return 0
