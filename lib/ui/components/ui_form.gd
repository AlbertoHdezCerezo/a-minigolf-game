class_name UiForm
extends VBoxContainer
## A list of named settings under a heading. Its rows are UiFormRows, and it makes their
## labels all as wide, so their controls line up. It holds no values and has no button to
## send them: each control says its own change, so every change is its owner's to keep at
## once. ARC-21.

## What the settings are of. None, and it has no heading.
@export var heading: String = "":
	set(value):
		heading = value
		_show()
## How wide the label of every row is.
@export_range(0.0, 400.0, 1.0, "suffix:px") var label_width: float = 96.0:
	set(value):
		label_width = value
		_show()

@onready var _heading: Label = %Heading


func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	_show()


## Returns its rows, in order.
func get_rows() -> Array[UiFormRow]:
	var rows: Array[UiFormRow] = []
	for child: Node in get_children():
		if child is UiFormRow:
			rows.append(child as UiFormRow)
	return rows


func _show() -> void:
	if not is_node_ready():
		return
	_heading.text = heading
	_heading.visible = not heading.is_empty()
	for row: UiFormRow in get_rows():
		row.label_width = label_width


func _on_child_entered_tree(child: Node) -> void:
	if child is UiFormRow:
		(child as UiFormRow).label_width = label_width
