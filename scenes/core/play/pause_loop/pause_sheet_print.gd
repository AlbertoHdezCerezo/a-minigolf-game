class_name PauseSheetPrint
extends PaperPrint
## What is written on the sheet of a pause: that the level waits, its name, and how to play on.
## FLOW-09.

@onready var _name: Label = %Name


## Writes [param level_name].
func show_name(level_name: String) -> void:
	_name.text = level_name
	refresh()
