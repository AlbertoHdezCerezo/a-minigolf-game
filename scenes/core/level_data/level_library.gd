class_name LevelLibrary
extends FileLibrary
## The levels there are: the files that ship with the game and the ones saved on this
## computer. A shipped level that is changed and saved becomes the person's own copy, which
## takes its place here and leaves the game's file as it was. EDIT-15, ARC-22.

## Where the levels that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/levels"
## Where levels made on this computer are saved.
const SAVED_DIRECTORY: String = "user://levels"
## What the file of a level with no name is called.
const UNTITLED: String = "untitled"


## A library of the levels in [param directories], later ones first when two share an id. The
## last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	super(LevelData.store, directories)


## Returns the id a level named [param level_name] is saved with, which no other level has.
## [param own] is the one it has now, or empty: it is free for it to keep.
func id_for(level_name: String, own: StringName) -> StringName:
	return free_id(UNTITLED if level_name.is_empty() else level_name, [], own)
