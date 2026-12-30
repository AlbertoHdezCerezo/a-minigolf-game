class_name ClockText
extends RefCounted
## Writes a time as a clock does, in minutes and seconds.

const _SECONDS_PER_MINUTE: int = 60


## Returns [param seconds] as minutes and seconds, such as 1:07.
static func of(seconds: int) -> String:
	@warning_ignore("integer_division")  # Whole minutes are wanted.
	return "%d:%02d" % [seconds / _SECONDS_PER_MINUTE, seconds % _SECONDS_PER_MINUTE]
