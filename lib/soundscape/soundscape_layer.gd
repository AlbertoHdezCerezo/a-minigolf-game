@abstract class_name SoundscapeLayer
extends EditableConfig
## One of the sounds a [Soundscape] is made of. A kind of layer extends this with its
## settings and the player it makes, and has a word in [SoundscapeFormat]: nothing else knows
## which kinds there are. ARC-36.

## How loud the layer is within its soundscape, from 0 to 1.
@export_range(0.0, 1.0, 0.01) var volume: float = 0.5

## Makes the node that plays this layer for as long as it is in the tree.
@abstract func new_player() -> SoundscapeLayerPlayer

## Why the layer cannot be played, such as a sound that is not there; empty when it can.
@abstract func get_problem() -> String


## The settings of the layer, as a file holds them.
func get_values() -> Dictionary:
	return ConfigValues.of(self)


## Sets the settings [param values] holds, but for the keys in [param skipped]. Returns why
## they were refused, or an empty text.
func read_values(values: Dictionary, skipped: PackedStringArray) -> String:
	return ConfigValues.read_into(self, values, skipped)
