class_name UiChoice
extends UiButtonGroup
## One of several: a tool's mode, the tools themselves. It owns which option is on, so no two
## can be: where each goes on by itself, use a UiToolbar. A press on the option already picked
## changes nothing and is said apart, and an option picked from code is shown and says nothing.
## ARC-21, ARC-11.

## The player picked another option.
signal picked(index: int)
## The player pressed the option at [param index], which was already picked.
signal pressed_again(index: int)

## The option that is on.
@export var picked_index: int = 0:
	set(value):
		picked_index = value
		_show_on()


func _is_on(index: int) -> bool:
	return index == picked_index


func _press(index: int) -> void:
	if index == picked_index:
		pressed_again.emit(index)
		return
	picked_index = index
	picked.emit(index)
