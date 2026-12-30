class_name LevelEditorGroundOptions
extends VBoxContainer
## The options of the Ground tool, beside it in the editor's HUD: whether a drag leaves
## the ground out under its cells or puts it back, and how far down the ground of the
## whole level goes, in steps. It shows what it is told and says what the person picks.
## The depth is said as the slider moves and once more when it is let go, kept or not, so
## whoever owns it makes one change of a whole drag. ARC-21.

## The person picked solid ground, or none.
signal solid_picked(is_solid: bool)
## The person moved the depth to [param depth] steps.
signal depth_changed(depth: int)
## The person let the depth go. Not kept, the drag was called off.
signal depth_settled(is_kept: bool)

## Whether a drag puts solid ground back; it leaves the ground out when not.
@export var is_solid: bool = false:
	set(value):
		is_solid = value
		_show()
## The most steps the ground can go down.
@export var max_depth: int = 8:
	set(value):
		max_depth = value
		_show()
## How many steps down the ground goes.
@export var depth: int = 2:
	set(value):
		depth = value
		_show()

@onready var _kind: UiChoice = %Kind
@onready var _depth: UiSlider = %Depth
@onready var _depth_value: Label = %DepthValue


func _ready() -> void:
	_kind.picked.connect(_on_kind_picked)
	_depth.value_changed.connect(_on_depth_value_changed)
	_depth.drag_ended.connect(_on_depth_drag_ended)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_kind.picked_index = 1 if is_solid else 0
	_depth.max_value = max_depth
	_depth.value = depth
	# The slider holds the depth within its ends: the number says what it shows.
	_depth_value.text = str(roundi(_depth.value))


func _on_kind_picked(index: int) -> void:
	is_solid = index == 1
	solid_picked.emit(is_solid)


func _on_depth_value_changed(value: float) -> void:
	var steps: int = roundi(value)
	if steps == depth:
		return
	depth = steps
	depth_changed.emit(steps)


## A drag that is called off puts the slider back without a word: the depth follows it.
func _on_depth_drag_ended(is_kept: bool) -> void:
	depth = roundi(_depth.value)
	depth_settled.emit(is_kept)
