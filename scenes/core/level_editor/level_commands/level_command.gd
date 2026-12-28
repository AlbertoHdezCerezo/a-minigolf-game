class_name LevelCommand
extends RefCounted
## One change to a level, with a name and a few words that say what it does. It only knows how
## to make the change: [LevelEditHistory] runs it, and takes it back. [LevelCommandLibrary]
## has every command there is. EDIT-03.

## What the command is called in code and in text.
var name: StringName
## The key of the text that tells a person what the command does.
var description: StringName

var _operation: Callable


## [param operation] takes the level and changes it.
func _init(command_name: StringName, text_key: StringName, operation: Callable) -> void:
	name = command_name
	description = text_key
	_operation = operation


## Makes the change on [param level].
func run(level: LevelData) -> void:
	_operation.call(level)
