class_name HoleLibrary
extends FileLibrary
## The holes there are: the files that ship with the game and the ones saved on this
## computer. A shipped hole that is changed and saved becomes the person's own copy, which
## takes its place here and leaves the game's file as it was. EDIT-15, ARC-22.

## Where the holes that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/levels"
## Where holes made on this computer are saved. The folder keeps its first name, so the ones
## saved before still open.
const SAVED_DIRECTORY: String = "user://levels"
## What the file of a hole with no name is called.
const UNTITLED: String = "untitled"


## A library of the holes in [param directories], later ones first when two share an id. The
## last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	super(HoleData.store, directories)


## Returns the id a hole named [param hole_name] is saved with, which no other hole has.
## [param own] is the one it has now, or empty: it is free for it to keep.
func id_for(hole_name: String, own: StringName) -> StringName:
	return free_id(UNTITLED if hole_name.is_empty() else hole_name, [], own)
