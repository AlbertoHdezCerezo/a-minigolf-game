class_name LevelEditorGroundTool
extends LevelEditorTool
## The Ground tool: a drag gives a block of cells the picked kind of ground: none, so their
## tiles float as a bridge does, or solid. With Shift the drag puts solid ground back
## whichever is picked. Its slider sets how far down the ground goes, for the whole level.
## While the tool is picked the cells without ground are outlined, in the ink.

## What the cells without ground are called, and an edit that leaves the ground out.
const NO_GROUND: String = "No ground"
## What an edit that puts the ground back is called.
const SOLID_GROUND: String = "Solid ground"
## What an edit of how far down the ground goes is called.
const DEPTH: String = "Ground depth"

## Whether a drag puts solid ground under its block; it leaves the ground out when not.
var is_solid: bool = false

var _depth_label: Label
var _depth_slider: HSlider


## Puts solid ground under every cell of [param area] through [param edit], or leaves it
## out when not [param with_ground].
static func set_area(edit: LevelEdit, area: Rect2i, with_ground: bool) -> void:
	for cell: Vector2i in cells_of(area):
		edit.set_ground(cell, with_ground)


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	label = "Ground"
	icon = LevelEditorIcons.GROUND
	hint = "Ground: choose what holds the tiles up"
	mark_note_place = LevelEditorOverlay.NotePlace.CHIP


func press(point: Vector2, is_alternate: bool) -> void:
	_begin(point)
	drag(point, is_alternate)


func drag(point: Vector2, is_alternate: bool) -> void:
	var to: Vector2i = cell_of(point)
	if _edit == null or not _takes_step(to, is_alternate):
		return
	var area: Rect2i = area_between(_from, to)
	var is_made_solid: bool = is_solid or is_alternate
	_edit.label = SOLID_GROUND if is_made_solid else NO_GROUND
	var action: String = NO_GROUND
	if is_made_solid:
		action = "Reset to solid" if is_alternate else "Solid"
	_show_gesture(area, action, false)
	_remake(func() -> void: set_area(_edit, area, is_made_solid))


## Sets how far down the ground goes, in height steps, as one step of undo.
func set_depth(steps: int) -> void:
	session.make(DEPTH, func(edit: LevelEdit) -> void: edit.set_ground_depth(steps))


func marked_cells() -> Array[Vector3i]:
	var open: Array[Vector3i] = []
	for cell: Vector2i in session.level.open_ground:
		open.append(Vector3i(cell.x, cell.y, _lowest_layer_at(cell)))
	return open


func get_mark_note(_count: int) -> String:
	return NO_GROUND


func add_options(host: Control) -> void:
	_add_modes(host)
	_add_depth(host)
	host.add_child(LevelEditorWidgets.key_pill("Reset", "Shift"))
	if not session.level_changed.is_connected(_show_depth):
		session.level_changed.connect(_show_depth)
	_show_depth()


## Adds the two kinds of ground a drag gives, one of them picked.
func _add_modes(host: Control) -> void:
	var group := ButtonGroup.new()
	var solid: LevelEditorButton = LevelEditorWidgets.choice(
		group, "Solid", "Ground all the way down", LevelEditorIcons.SOLID_GROUND, is_solid
	)
	solid.pressed.connect(func() -> void: is_solid = true)
	host.add_child(solid)
	var none: LevelEditorButton = LevelEditorWidgets.choice(
		group, "None", "No ground: the tiles float", LevelEditorIcons.NO_GROUND, not is_solid
	)
	none.pressed.connect(func() -> void: is_solid = false)
	host.add_child(none)


## Adds the slider of how far down the ground goes, with its number beside it.
func _add_depth(host: Control) -> void:
	var depth: PanelContainer = LevelEditorWidgets.frame()
	depth.name = &"DepthPill"
	var row: BoxContainer = LevelEditorWidgets.box(false)
	depth.add_child(row)
	var title: Label = LevelEditorWidgets.label("Depth")
	row.add_child(title)
	var slider: HSlider = LevelEditorWidgets.slider(LevelEditorWidgets.SHORT_SLIDER_WIDTH)
	slider.name = &"Depth"
	slider.min_value = 0
	slider.max_value = LevelFile.MAX_GROUND_DEPTH
	slider.step = 1
	slider.value = session.level.ground_depth
	slider.tooltip_text = "How far down the ground goes, for the whole level"
	slider.custom_minimum_size.y = LevelEditorWidgets.HEIGHT - 4.0
	slider.drag_started.connect(_on_depth_drag_started)
	slider.value_changed.connect(_on_depth_value_changed)
	slider.drag_ended.connect(release.unbind(1))
	row.add_child(slider)
	_depth_label = LevelEditorWidgets.label("")
	_depth_label.name = &"DepthLabel"
	_depth_label.custom_minimum_size.x = 14.0
	_depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_depth_label)
	host.add_child(depth)
	_depth_slider = slider


## The layer of the lowest tile on [param cell], or the active layer when it holds none.
func _lowest_layer_at(cell: Vector2i) -> int:
	for layer: int in session.level.layers.size():
		if session.level.layers[layer].tiles.has(cell):
			return layer
	return session.active_layer


## Shows the level's depth on the slider and beside it: an undo changes it too.
func _show_depth() -> void:
	if _depth_label != null and is_instance_valid(_depth_label):
		_depth_label.text = str(session.level.ground_depth)
	if _depth_slider != null and is_instance_valid(_depth_slider):
		_depth_slider.set_value_no_signal(session.level.ground_depth)


## A press on the slider begins a gesture as a press on the level does: it is one step of
## undo, and Esc calls it off.
func _on_depth_drag_started() -> void:
	cancel()
	_edit = session.begin(DEPTH)


## The slider only changes the level inside its gesture: once that is called off, it
## shows the level's depth again whatever the pointer does.
func _on_depth_value_changed(value: float) -> void:
	if _edit != null:
		_edit.set_ground_depth(roundi(value))
	_show_depth()
