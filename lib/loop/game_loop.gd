class_name GameLoop
extends Node
## The main loop: it plays one Loop at a time, as its child, and moves between loops. It is
## told the loops of the game, what each starts with, and which loop follows which outcome;
## when the loop being played ends, it starts the next one. An outcome that leads nowhere
## finishes the game.
## Only the loop being played has the focus: its controller is on, and goes off when the
## loop is replaced or the game finishes.
## Named GameLoop because Godot has a MainLoop of its own. ARC-17.

## The loop being played changed to [param loop].
signal loop_changed(loop: Loop)
## A loop ended with an outcome that leads nowhere: the game is over.
signal finished

## The scene of each loop, by name.
var _scenes: Dictionary[StringName, PackedScene] = {}
## What each loop always starts with, by name.
var _data: Dictionary[StringName, Dictionary] = {}
## The loop that follows each outcome of each loop: `_transitions[from][outcome]`.
var _transitions: Dictionary[StringName, Dictionary] = {}
var _active: Loop
var _active_name: StringName


## Adds a loop of the game: [param scene]'s root is a Loop. [param data] is what the loop
## starts with, whichever loop comes before it: the same scene can be added under several
## names, each with its own data. What the loop before ended with is added on top.
func add_loop(loop_name: StringName, scene: PackedScene, data: Dictionary = {}) -> void:
	_scenes[loop_name] = scene
	_data[loop_name] = data


## When [param from] ends with [param outcome], [param to] starts, with its own data and
## the data [param from] ended with.
func add_transition(from: StringName, outcome: StringName, to: StringName) -> void:
	if not _transitions.has(from):
		_transitions[from] = {}
	_transitions[from][outcome] = to


## Plays [param loop_name], in place of the loop being played. A loop that follows itself
## starts again without being rebuilt. A running loop replaced this way is freed as it is,
## without its own tidying up: loops change when the one being played ends.
func start(loop_name: StringName, data: Dictionary = {}) -> void:
	if not _scenes.has(loop_name):
		push_error("GameLoop: no loop is named '%s'." % loop_name)
		return
	var starts_with: Dictionary = _data[loop_name].merged(data, true)
	if _active and _active_name == loop_name:
		_set_focus(_active, true)
		_active.start(starts_with)
		return
	var root: Node = _scenes[loop_name].instantiate()
	if root is not Loop:
		push_error("GameLoop: the scene of '%s' is not a Loop." % loop_name)
		root.free()
		return
	_drop_active()
	_active = root as Loop
	_active_name = loop_name
	_active.ended.connect(_on_active_ended)
	add_child(_active)
	_set_focus(_active, true)
	_active.start(starts_with)
	loop_changed.emit(_active)


## The loop being played, or null before the first one starts.
func get_active() -> Loop:
	return _active


func _drop_active() -> void:
	if not _active:
		return
	_active.ended.disconnect(_on_active_ended)
	_set_focus(_active, false)
	remove_child(_active)
	_active.queue_free()
	_active = null


func _set_focus(loop: Loop, has_focus: bool) -> void:
	if loop.controller:
		loop.controller.enabled = has_focus


func _on_active_ended(outcome: StringName, data: Dictionary) -> void:
	var next: Dictionary = _transitions.get(_active_name, {})
	if not next.has(outcome):
		_set_focus(_active, false)
		finished.emit()
		return
	var following: StringName = next[outcome]
	start(following, data)
