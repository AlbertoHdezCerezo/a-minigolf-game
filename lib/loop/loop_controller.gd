class_name LoopController
extends Node
## Where a loop's input comes in: it turns keys and touches into what the player asks for,
## and its loop decides what to do. It is off until the GameLoop gives its loop the focus,
## so only the part of the game in front answers the player. Off, neither this node nor the
## nodes under it (a DragInputRouter, a TapDetector) receive input, and it says so for its
## loop to turn off what else takes presses, as its HUD. ARC-17.

## It was turned on or off.
signal enabled_changed(is_enabled: bool)

## Whether this takes input. The GameLoop sets it: on for the loop being played, off otherwise.
var enabled: bool = false:
	set(value):
		if value == enabled:
			return
		enabled = value
		process_mode = PROCESS_MODE_INHERIT if enabled else PROCESS_MODE_DISABLED
		enabled_changed.emit(enabled)


func _init() -> void:
	process_mode = PROCESS_MODE_DISABLED
