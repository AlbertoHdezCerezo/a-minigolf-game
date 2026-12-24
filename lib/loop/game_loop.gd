class_name GameLoop
extends Node
## The main loop: it plays one Loop at a time, as its child, and moves between loops. It is
## told the loops of the game and which loop follows which outcome; when the loop being
## played ends, it starts the next one. An outcome that leads nowhere finishes the game.
## Only the loop being played has the focus: its controller is on, and goes off when the
## loop is replaced or the game finishes.
## Named GameLoop because Godot has a MainLoop of its own. ARC-17.

## The loop being played changed to [param loop].
signal loop_changed(loop: Loop)
## A loop ended with an outcome that leads nowhere: the game is over.
signal finished

## The scene of each loop, by name.
var _scenes: Dictionary[StringName, PackedScene] = {}
## The loop that follows each outcome of each loop: `_transitions[from][outcome]`.
var _transitions: Dictionary[StringName, Dictionary] = {}
var _active: Loop
var _active_name: StringName


## Adds a loop of the game: [param scene]'s root is a Loop.
func add_loop(loop_name: StringName, scene: PackedScene) -> void:
	_scenes[loop_name] = scene


## When [param from] ends with [param outcome], [param to] starts, with the data
## [param from] ended with.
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
	if _active and _active_name == loop_name:
		_set_focus(_active, true)
		_active.start(data)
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
	_active.start(data)
	loop_changed.emit(_active)


## The loop being played, or null before the first one starts.
func get_active() -> Loop:
	return _active


## The name of the loop being played, or an empty one before the first one starts.
func get_active_name() -> StringName:
	return _active_name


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
