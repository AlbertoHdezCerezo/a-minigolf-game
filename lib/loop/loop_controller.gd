class_name LoopController
extends Node
## Where a loop's input comes in: it turns keys and touches into what the player asks for,
## and its loop decides what to do. It is off until the GameLoop gives its loop the focus,
## so only the part of the game in front answers the player. Off, neither this node nor the
## nodes under it (a DragInputRouter, a TapDetector) receive input. ARC-17.

## Whether this takes input. The GameLoop sets it: on for the loop being played, off otherwise.
var enabled: bool = false:
	set(value):
		enabled = value
		process_mode = PROCESS_MODE_INHERIT if enabled else PROCESS_MODE_DISABLED


func _init() -> void:
	process_mode = PROCESS_MODE_DISABLED
