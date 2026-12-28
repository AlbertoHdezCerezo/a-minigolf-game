class_name GameLoop
extends Node
## Plays one Loop at a time, as its child, and moves between loops. It is told the loops it
## can play, what each starts with, and which loop follows which outcome; when the loop being
## played ends, it starts the next one. An outcome that leads nowhere finishes it.
## It is the main loop of the game, or it plays the loops that a Loop holds
## ([member Loop.nested_loop]).
## Only the loop being played has the focus, while it runs, and only while this has the focus
## too.
## Named GameLoop because Godot has a MainLoop of its own. ARC-17, ARC-25.

## The loop being played changed to [param loop].
signal loop_changed(loop: Loop)
## A loop ended with an outcome that leads nowhere: the game is over, or the loop that holds
## this decides what comes next. [param outcome] and [param data] are what the loop ended with.
signal finished(outcome: StringName, data: Dictionary)

## The loop that holds this, handed to each loop it plays; null for the main loop. That loop
## sets it.
var parent_loop: Loop
## Whether the loop being played may take input. The main loop always has the focus; the loop
## that holds this sets it from its own.
var has_focus: bool = true:
	set(value):
		has_focus = value
		_pass_focus()

## The scene of each loop, by name.
var _scenes: Dictionary[StringName, PackedScene] = {}
## What each loop always starts with, by name.
var _data: Dictionary[StringName, Dictionary] = {}
## The loop that follows each outcome of each loop: `_transitions[from][outcome]`.
var _transitions: Dictionary[StringName, Dictionary] = {}
var _active: Loop
var _active_name: StringName


## Adds a loop to play: [param scene]'s root is a Loop. [param data] is what the loop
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
		_active.start(starts_with)
		_pass_focus()
		return
	var root: Node = _scenes[loop_name].instantiate()
	if root is not Loop:
		push_error("GameLoop: the scene of '%s' is not a Loop." % loop_name)
		root.free()
		return
	_drop_active()
	_active = root as Loop
	_active_name = loop_name
	_active.parent_loop = parent_loop
	_active.ended.connect(_on_active_ended)
	add_child(_active)
	_active.start(starts_with)
	_pass_focus()
	loop_changed.emit(_active)


## The loop being played, or null before the first one starts.
func get_active() -> Loop:
	return _active


func _drop_active() -> void:
	if not _active:
		return
	_active.ended.disconnect(_on_active_ended)
	_active.has_focus = false
	remove_child(_active)
	_active.queue_free()
	_active = null


## A loop that ended gets no focus, whoever gives it to this.
func _pass_focus() -> void:
	if _active:
		_active.has_focus = has_focus and _active.is_running


func _on_active_ended(outcome: StringName, data: Dictionary) -> void:
	var next: Dictionary = _transitions.get(_active_name, {})
	if not next.has(outcome):
		_pass_focus()
		finished.emit(outcome, data)
		return
	var following: StringName = next[outcome]
	start(following, data)
