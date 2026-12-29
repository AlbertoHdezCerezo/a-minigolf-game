class_name LevelEditorTabData
extends RefCounted
## One level open in the editor, as its tab keeps it: the level and its history, the layer
## being edited, the file it is saved in and whether it has changes not saved. Whoever edits
## and saves the level keeps these up to date, and tells the tabs to show them again.
## ARC-21, EDIT-19, EDIT-20.

## The level.
var level: LevelData
## Every change to the level, with its undo and redo.
var history: LevelEditHistory
## Where the layer being edited is, 0 being the lowest. It stays the same layer when others
## come, go or move, and when that is undone; when it goes itself, the nearest takes over.
var active_layer: int = 0:
	set(value):
		active_layer = clampi(value, 0, level.layers.size() - 1)
		_edited = level.layers[active_layer].identity
## The file the level is saved in, when it has one.
var file_name: String = ""
## Whether the level has no change that is not saved.
var is_saved: bool = true
## Why the level could not be saved, to be read, until it is saved or changed.
var problem: String = ""

## The layer being edited, wherever it is.
var _edited: RefCounted


func _init(opened: LevelData = LevelData.new()) -> void:
	level = opened
	history = LevelEditHistory.new(level)
	history.changed.connect(_follow_layer)
	active_layer = 0


func _follow_layer() -> void:
	var place: int = active_layer
	for index: int in level.layers.size():
		if level.layers[index].identity == _edited:
			place = index
	active_layer = place
