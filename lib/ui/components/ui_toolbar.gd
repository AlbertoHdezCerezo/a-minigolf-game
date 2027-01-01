class_name UiToolbar
extends UiButtonGroup
## A row or a column of buttons, each turned on and off by itself. Where only one can be on,
## use a UiChoice. One turned on from code is shown and says nothing. ARC-21, ARC-11.

## The player turned the option at [param index] on or off.
signal toggled(index: int, is_on: bool)

## Which options are on, in their order. Those left out are off.
@export var on: Array[bool] = []:
	set(value):
		on = value
		_show_on()


func _is_on(index: int) -> bool:
	return index < on.size() and on[index]


func _press(index: int) -> void:
	var next: Array[bool] = []
	for each: int in _buttons.size():
		next.append(_is_on(each) != (each == index))
	on = next
	toggled.emit(index, on[index])
