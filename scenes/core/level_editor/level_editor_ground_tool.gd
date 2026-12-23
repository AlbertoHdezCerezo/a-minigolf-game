class_name LevelEditorGroundTool
extends LevelEditorTool
## The Ground tool: a drag gives a block of cells the picked kind of ground: none, so their
## tiles float as a bridge does, or solid. With Shift the drag puts solid ground back
## whichever is picked. Its slider sets how far down the ground goes, for the whole level.
## While the tool is picked the cells without ground are outlined.

## Cells with no ground are marked in the ink.
const MARK_COLOR: Color = LevelEditorLook.INK

## Whether a drag puts solid ground under its block; it leaves the ground out when not.
var is_solid: bool = false

var _from: Vector2i
## The edit of a drag of the depth slider in progress, or null.
var _depth_edit: LevelEdit
var _depth_label: Label
var _depth_slider: HSlider


## Puts solid ground under every cell of [param area] through [param edit], or leaves it
## out.
static func set_area(edit: LevelEdit, area: Rect2i, is_solid: bool) -> void:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			edit.set_ground(Vector2i(x, y), is_solid)


func get_label() -> String:
	return "Ground"


func get_hint() -> String:
	return "Ground: choose what holds the tiles up"


func press(point: Vector2, is_alternate: bool) -> void:
	_from = cell_of(point)
	_edit = session.begin("")
	drag(point, is_alternate)


func drag(point: Vector2, is_alternate: bool) -> void:
	var to: Vector2i = cell_of(point)
	if _edit == null or _is_same_step(to, is_alternate):
		return
	var area: Rect2i = area_between(_from, to)
	var is_made_solid: bool = is_solid or is_alternate
	_edit.label = "Solid ground" if is_made_solid else "No ground"
	var action: String = "Reset to solid" if is_alternate else _edit.label.split(" ")[0]
	_show_gesture(area, "No ground" if not is_made_solid else action, false)
	_edit.batch(
		func() -> void:
			_edit.reset()
			set_area(_edit, area, is_made_solid)
	)


## A drag of the depth slider is a gesture too: it is called off with the rest.
func cancel() -> void:
	super()
	if _depth_edit != null:
		session.cancel(_depth_edit)
		_depth_edit = null
		_show_depth()


func _is_busy() -> bool:
	return super() or _depth_edit != null


## Sets how far down the ground goes, in height steps, as one step of undo.
func set_depth(steps: int) -> void:
	var edit: LevelEdit = session.begin("Ground depth")
	edit.set_ground_depth(steps)
	session.commit(edit)


func marked_cells() -> Array[Vector3i]:
	var open: Array[Vector3i] = []
	for cell: Vector2i in session.level.open_ground:
		open.append(Vector3i(cell.x, cell.y, _lowest_layer_at(cell)))
	return open


func get_mark_color() -> Color:
	return MARK_COLOR


func get_mark_note(_count: int) -> String:
	return "No ground"


func get_mark_note_place() -> LevelEditorOverlay.NotePlace:
	return LevelEditorOverlay.NotePlace.CHIP


func add_options(host: Control) -> void:
	var group := ButtonGroup.new()
	for is_mode_solid: bool in [true, false]:
		var mode: LevelEditorButton = LevelEditorWidgets.toggle(
			"Solid" if is_mode_solid else "None",
			"Ground all the way down" if is_mode_solid else "No ground: the tiles float",
			LevelEditorIcons.SOLID_GROUND if is_mode_solid else LevelEditorIcons.NO_GROUND
		)
		mode.name = &"Solid" if is_mode_solid else &"None"
		mode.button_group = group
		mode.set_pressed_no_signal(is_solid == is_mode_solid)
		mode.pressed.connect(func() -> void: is_solid = is_mode_solid)
		host.add_child(mode)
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
	slider.value_changed.connect(_on_depth_changed)
	slider.drag_ended.connect(_on_depth_drag_ended.unbind(1))
	row.add_child(slider)
	_depth_label = LevelEditorWidgets.label("")
	_depth_label.name = &"DepthLabel"
	_depth_label.custom_minimum_size.x = 14.0
	_depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_depth_label)
	host.add_child(depth)
	host.add_child(LevelEditorWidgets.key_pill("Reset", "Shift"))
	_depth_slider = slider
	if not session.level_changed.is_connected(_show_depth):
		session.level_changed.connect(_show_depth)
	_show_depth()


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


func _on_depth_drag_started() -> void:
	_depth_edit = session.begin("Ground depth")


func _on_depth_changed(value: float) -> void:
	if _depth_edit != null:
		_depth_edit.set_ground_depth(roundi(value))
	else:
		set_depth(roundi(value))
	_show_depth()


func _on_depth_drag_ended() -> void:
	if _depth_edit != null:
		session.commit(_depth_edit)
		_depth_edit = null
