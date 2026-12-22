class_name Loop
extends Node
## One part of the game, with a start and an end: a level being played, the level selection,
## the options menu. A loop knows how it starts and how it ends, and nothing about the other
## loops: a GameLoop starts it, listens to it, gives its controller the focus and decides
## what comes next. ARC-17.

## The loop is over. [param outcome] says how; [param data] carries what the next loop needs.
signal ended(outcome: StringName, data: Dictionary)

## Where the loop's input comes in, if it takes any. The GameLoop turns it on while this is
## the loop being played.
@export var controller: LoopController

## True from the start of the loop to its end.
var is_running: bool = false


## Starts the loop, with what the loop before it ended with.
func start(data: Dictionary = {}) -> void:
	is_running = true
	_start(data)


## Ends the loop: for the loop's own script, as the last thing it does, because the GameLoop
## may free the loop before this returns. Ending a loop that is not running does nothing.
func end(outcome: StringName, data: Dictionary = {}) -> void:
	if not is_running:
		return
	is_running = false
	_end()
	ended.emit(outcome, data)


## How this loop starts. Each loop writes its own.
func _start(_data: Dictionary) -> void:
	pass


## How this loop tidies up when it ends. Each loop writes its own.
func _end() -> void:
	pass
