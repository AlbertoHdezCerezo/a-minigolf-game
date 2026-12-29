class_name Soundscape
extends EditableConfig
## What a place sounds like: layers of sound, each with its own volume. One with no layers is
## silence. It is kept as a readable file (see [SoundscapeFormat]) and played by a
## [SoundscapePlayer]. SND-01, ARC-36.

## Loads soundscapes from their files, and saves them.
static var store := SoundscapeStore.new()

## How loud all of it is, from 0 to 1.
@export_range(0.0, 1.0, 0.01) var volume: float = 0.45

## The name of its file, without the extension: two with the same one are the same soundscape.
## Empty for one that comes from no file.
var id: StringName
## What it is made of. All its layers play at once.
var layers: Array[SoundscapeLayer] = []


## Whether [param other] is this soundscape, or another reading of the same file.
func is_same_as(other: Soundscape) -> bool:
	return self == other or (other != null and not id.is_empty() and id == other.id)
