class_name Loop
extends Node
## One part of the game, with a start and an end: a level being played, the level selection,
## the options menu. A loop knows how it starts and how it ends, and nothing about the other
## loops: its owner starts it, listens to it, gives it the focus and decides what comes next.
## A loop can hold loops of its own, played by its nested GameLoop: a course that plays
## levels. It starts them, and hears from the nested GameLoop how the last one ended. Only the
## innermost loop answers the player: a loop hands its focus to its nested loops, or else to
## its controller. ARC-17, ARC-25.

## The loop is over. [param outcome] says how; [param data] carries what the next loop needs.
signal ended(outcome: StringName, data: Dictionary)

## Where the loop's input comes in, if it takes any. It is on while this loop has the focus,
## and off in a loop with a [member nested_loop], unless that loop takes it for the time its nested
## loops go without the focus.
@export var controller: LoopController

## Plays the loops this one holds, if any, as a child of this loop.
@export var nested_loop: GameLoop:
	set(value):
		nested_loop = value
		if nested_loop:
			nested_loop.parent_loop = self
		_pass_focus()

## The loop this one is played inside, to read from; null when the main loop plays it. The
## GameLoop that plays this loop sets it.
var parent_loop: Loop
## Whether this loop, or the loops it holds, may take input. Its owner sets it: the
## GameLoop that plays it, or whatever else holds it.
var has_focus: bool = false:
	set(value):
		has_focus = value
		_pass_focus()

## True from the start of the loop to its end.
var is_running: bool = false


## Starts the loop, with what the loop before it ended with.
func start(data: Dictionary = {}) -> void:
	is_running = true
	_start(data)


## Ends the loop: for the loop's own script, as the last thing it does, because its owner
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


func _pass_focus() -> void:
	if controller:
		controller.enabled = has_focus and nested_loop == null
	if nested_loop:
		nested_loop.has_focus = has_focus
