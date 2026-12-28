class_name LevelEditorTabData
extends RefCounted
## One level open in the editor, as its tab keeps it: the level, the file it is saved in
## and whether it has changes not saved. Whoever edits and saves the level keeps these up
## to date, and tells the tabs to show them again. ARC-21.

## The level.
var level: LevelData = LevelData.new()
## The file the level is saved in, when it has one.
var file_name: String = ""
## Whether the level has no change that is not saved.
var is_saved: bool = true
