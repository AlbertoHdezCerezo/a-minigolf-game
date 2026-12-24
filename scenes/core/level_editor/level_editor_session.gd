class_name LevelEditorSession
extends RefCounted
## What the editor is working on: the level, the history of its edits, the layer the tools
## act on and the layers that are hidden. The tools, the keyboard, the buttons and the text
## commands all change the level through it, with a LevelEdit, so they share one undo.
##
## [codeblock]
## session.make("Add layer", func(edit: LevelEdit) -> void: edit.add_layer(1))
## # A gesture shows its edit while it is made, and keeps it or calls it off at its end.
## var edit: LevelEdit = session.begin("Place tiles")
## edit.set_tile(session.active_layer, cell, LevelTile.new(&"floor"))
## session.commit(edit)
## [/codeblock]

## The level changed: an edit was made, taken back or done again, or another level opened.
signal level_changed
## Another layer is the one the tools act on.
signal active_layer_changed
## A layer was hidden or shown.
signal hidden_layers_changed
## Another level was opened in place of the one before.
signal level_opened

## The tiles a level is built from.
var tileset: CourseTileset
## The level being edited.
var level: LevelData:
	get:
		return _level
## The edits made to the level.
var history: LevelEditHistory = LevelEditHistory.new()
## The layer the tools act on. It stays within the level's layers.
var active_layer: int:
	get:
		return _active_layer
	set(value):
		var layer: int = clampi(value, 0, _level.layers.size() - 1)
		_active = _level.layers[layer]
		if layer != _active_layer:
			_active_layer = layer
			active_layer_changed.emit()

var _level: LevelData = LevelData.new()
var _active_layer: int = 0
# The active layer itself: the tools stay on it when layers are added, removed or moved
# under it.
var _active: LevelLayer
# The edit begun last, until it is kept or called off.
var _open_edit: LevelEdit
# The hidden layers. They are kept by layer, not by number: layers change places.
var _hidden: Dictionary[LevelLayer, bool] = {}


func _init(course_tileset: CourseTileset) -> void:
	tileset = course_tileset
	_active = _level.layers[0]


## Opens [param another] level in place of the one being edited: its history starts empty.
func open(another: LevelData) -> void:
	_level = another
	_hidden.clear()
	_active_layer = 0
	_active = _level.layers[0]
	_open_edit = null
	history.clear()
	level_opened.emit()
	level_changed.emit()
	active_layer_changed.emit()


## Makes one edit of the level with [param change], which is given the edit, and keeps it:
## one step of undo, however much it changes, announced once. Returns the edit, which is
## empty when the level is as it was.
func make(label: String, change: Callable) -> LevelEdit:
	var edit: LevelEdit = begin(label)
	edit.batch(change.bind(edit))
	commit(edit)
	return edit


## Starts an edit of the level. What it changes shows at once; [method commit] keeps it.
func begin(label: String) -> LevelEdit:
	var edit := LevelEdit.new(_level, label)
	edit.changed.connect(_on_edit_changed)
	_open_edit = edit
	return edit


## Keeps [param edit] in the history, so it can be undone.
func commit(edit: LevelEdit) -> void:
	if edit == _open_edit:
		_open_edit = null
	history.push(edit)


## Calls [param edit] off: the level is as it was before it, and nothing is kept.
func cancel(edit: LevelEdit) -> void:
	if edit == _open_edit:
		_open_edit = null
	edit.reset()


## Whether an edit is neither kept nor called off yet: a gesture in progress, even one that
## has changed nothing so far. The history waits for it, or the gesture's next step would
## take back what an undo did.
func has_open_edit() -> bool:
	return _open_edit != null


## Takes the last edit back. Returns whether it did: there may be none, and an edit in
## progress is not undone under.
func undo() -> bool:
	return not has_open_edit() and history.undo() != null


## Does again the edit last taken back. Returns whether it did.
func redo() -> bool:
	return not has_open_edit() and history.redo() != null


## Whether the layer at [param index] is left out of the view.
func is_layer_hidden(index: int) -> bool:
	return index >= 0 and index < _level.layers.size() and _hidden.has(_level.layers[index])


## Hides the layer at [param index] in the view, or shows it again. A hidden layer is still
## part of the level: it is saved and played.
func set_layer_hidden(index: int, is_hidden: bool) -> void:
	if index < 0 or index >= _level.layers.size() or is_hidden == is_layer_hidden(index):
		return
	if is_hidden:
		_hidden[_level.layers[index]] = true
	else:
		_hidden.erase(_level.layers[index])
	hidden_layers_changed.emit()


## The level as the view shows it: the same layers, the hidden ones without their tiles,
## and the ramps that join two layers that show.
func visible_level() -> LevelData:
	var shown := LevelData.new()
	shown.name = _level.name
	shown.biome = _level.biome
	shown.ground_depth = _level.ground_depth
	shown.open_ground = _level.open_ground
	shown.layers.clear()
	for layer: LevelLayer in _level.layers:
		shown.layers.append(LevelLayer.new() if _hidden.has(layer) else layer)
	for ramp: LevelRamp in _level.ramps:
		if not (is_layer_hidden(ramp.from.layer) or is_layer_hidden(ramp.to.layer)):
			shown.ramps.append(ramp)
	return shown


func _on_edit_changed() -> void:
	# Layers may have changed places or gone: the tools stay on their layer, or go to the
	# nearest one when it is gone.
	var layer: int = _level.layers.find(_active)
	if layer < 0:
		layer = clampi(_active_layer, 0, _level.layers.size() - 1)
		_active = _level.layers[layer]
	# The layer is right before anyone is told the level changed.
	var has_moved: bool = layer != _active_layer
	_active_layer = layer
	level_changed.emit()
	if has_moved:
		active_layer_changed.emit()
