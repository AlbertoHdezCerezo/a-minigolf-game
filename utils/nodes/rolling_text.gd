class_name RollingText
extends HBoxContainer
## A text that changes one character at a time: each character is a RollingTextCell, and only
## the ones that change slide. Characters keep their place counted from the right, so the
## units of a counter stay the units when it grows a digit. A text that gets shorter drops
## its characters on the left at once. It can keep the room of its longest text, so whatever
## is around it does not move when a counter grows. It shows text once it is in the tree.

const CELL: PackedScene = preload("res://utils/nodes/rolling_text_cell.tscn")
const SEPARATION: StringName = &"separation"

## Time a character takes to change.
@export_range(0.0, 2.0, 0.01, "suffix:s") var slide_time: float = 0.5
## A text as long as the longest one expected, such as 00:00: the node always keeps that
## much room, and a shorter text sits on the right of it. Which digits it is made of does not
## matter.
@export var longest_text: String = "":
	set(value):
		longest_text = value
		if is_node_ready():
			_reserve()

## The text shown.
var text: String:
	get:
		return _text

var _text: String = ""
## One cell per character, from left to right.
var _cells: Array[RollingTextCell] = []


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	# The characters of one text stand side by side, whatever the theme puts between boxes.
	add_theme_constant_override(SEPARATION, 0)
	_reserve()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_reserve()


## Shows [param new_text] in place of the text shown: the characters that change slide, or
## change at once when [param is_animated] is off.
func show_text(new_text: String, is_animated: bool = true) -> void:
	_text = new_text
	while _cells.size() < new_text.length():
		var cell: RollingTextCell = CELL.instantiate()
		add_child(cell)
		move_child(cell, 0)
		_cells.push_front(cell)
	while _cells.size() > new_text.length():
		var dropped: RollingTextCell = _cells.pop_front()
		dropped.queue_free()
	for index: int in _cells.size():
		_cells[index].slide_time = slide_time
		_cells[index].show_text(new_text[index], is_animated)


## Swells each character by up to [param amount] of its size, as a wave that rolls through them from
## left to right: [param phase] is how far it has come, from 0 to 1 and round again, and each
## character is [param lag] of a wave behind the one before it.
func show_wave(amount: float, phase: float, lag: float) -> void:
	for index: int in _cells.size():
		var height: float = 0.5 - 0.5 * cos((phase - lag * index) * TAU)
		_cells[index].pivot_offset = _cells[index].size / 2.0
		_cells[index].scale = Vector2.ONE * (1.0 + amount * height)


## Keeps the room of the longest text, measured in a label's font.
func _reserve() -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var font_size: int = get_theme_font_size(&"font_size", &"Label")
	custom_minimum_size.x = RollingTextCell.width_of(longest_text, font, font_size)
