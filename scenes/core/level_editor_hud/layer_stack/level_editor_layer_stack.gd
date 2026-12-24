class_name LevelEditorLayerStack
extends VBoxContainer
## The layers of the level in the editor's HUD, the highest at the top: a row each with
## a tile seen from the side, white for the picked layer and faint for the others, its
## height, an eye that shows or hides it, a grip and a cross that removes it, between a
## button that adds a layer above them and one that adds a layer below. Under the pointer
## a row fills with the ink, and all that is on it turns to the inverse. A press on a row
## picks its layer, and a drag puts it in another place. The last layer cannot be
## removed. It shows the layers it is told and asks for what the person does. While a
## row is dragged it moves the row itself, so the finger keeps it, and says where the
## layer went once the finger lifts; a drag that is called off puts the row back. ARC-21.

## The person picked the layer at [param index] of the layers shown.
signal layer_picked(index: int)
## The person asked for a new layer, above the others or below them.
signal layer_add_requested(is_above: bool)
## The person asked to remove the layer at [param index].
signal layer_remove_requested(index: int)
## The person showed or hid the layer at [param index].
signal layer_shown_changed(index: int, is_shown: bool)
## The person dragged the layer at [param index] up, [param by] below zero, or down, by
## that many places.
signal layer_moved(index: int, by: int)

const ROW: PackedScene = preload("res://lib/ui/components/ui_list_row.tscn")
const ICON_BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")
const EYE: Texture2D = preload("res://scenes/core/level_editor_hud/icons/eye.svg")
const EYE_OFF: Texture2D = preload("res://scenes/core/level_editor_hud/icons/eye_off.svg")
const LAYER: Texture2D = preload("res://scenes/core/level_editor_hud/icons/layer.svg")
const GRIP: Texture2D = preload("res://scenes/core/level_editor_hud/icons/grip.svg")
const ICON: Script = preload("res://lib/ui/components/ui_icon.gd")
## How large a layer's tile is drawn, and its grip.
const TILE_SIZE: Vector2 = Vector2(48.0, 22.0)
const GRIP_SIZE: Vector2 = Vector2(14.0, 14.0)
const CROSS: Texture2D = preload("res://lib/ui/components/icons/close.svg")

## The rows, from the top, and the eye and the cross of each.
var _rows: Array[UiListRow] = []
var _eyes: Dictionary[UiListRow, UiIconButton] = {}
var _crosses: Dictionary[UiListRow, UiIconButton] = {}
var _tiles: Dictionary[UiListRow, TextureRect] = {}
var _grips: Dictionary[UiListRow, TextureRect] = {}
## The row of the picked layer.
var _picked: UiListRow
## Where the row being dragged was when its drag began, or -1.
var _drag_from: int = -1
## Whether the layer of each row is hidden.
var _hidden: Dictionary[UiListRow, bool] = {}

@onready var _row_box: VBoxContainer = %Rows
@onready var _add_above: UiIconButton = %AddAbove
@onready var _add_below: UiIconButton = %AddBelow


func _ready() -> void:
	_add_above.pressed.connect(layer_add_requested.emit.bind(true))
	_add_below.pressed.connect(layer_add_requested.emit.bind(false))


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show_inks()


## Shows a row for each of [param heights], from the top, with the one at [param picked]
## picked and those at [param hidden] with their eye shut.
func show_layers(
	heights: PackedInt32Array, picked: int, hidden: PackedInt32Array = PackedInt32Array()
) -> void:
	while _rows.size() < heights.size():
		_add_row()
	while _rows.size() > heights.size():
		_remove_row(_rows[-1])
	for index: int in _rows.size():
		var row: UiListRow = _rows[index]
		row.title = str(heights[index])
		if index == picked:
			_picked = row
		_hidden[row] = index in hidden
		_eyes[row].icon = EYE_OFF if _hidden[row] else EYE
		_crosses[row].is_disabled = _rows.size() <= 1
	_show_inks()


## Returns the row of the layer at [param index].
func get_row(index: int) -> UiListRow:
	return _rows[index]


## Returns the tile of the layer at [param index].
func get_tile(index: int) -> TextureRect:
	return _tiles[_rows[index]]


## Returns the eye of the layer at [param index].
func get_eye(index: int) -> UiIconButton:
	return _eyes[_rows[index]]


## Returns the cross of the layer at [param index].
func get_cross(index: int) -> UiIconButton:
	return _crosses[_rows[index]]


func _add_row() -> void:
	var row: UiListRow = ROW.instantiate()
	row.kind = UiPressable.Kind.BARE
	row.is_draggable = true
	row.size_step = UiScalesConfig.ControlSize.SM
	row.hover_fill = 1.0
	_row_box.add_child(row)
	var eye: UiIconButton = _make_button("Show or hide the layer")
	var cross: UiIconButton = _make_button("Remove the layer")
	cross.icon = CROSS
	var tile: TextureRect = _make_picture(LAYER, TILE_SIZE)
	var grip: TextureRect = _make_picture(GRIP, GRIP_SIZE)
	grip.set_script(ICON)
	row.get_leading().add_child(tile)
	row.get_trailing().add_child(eye)
	row.get_trailing().add_child(grip)
	row.get_trailing().add_child(cross)
	_tiles[row] = tile
	_grips[row] = grip
	row.pressed.connect(_on_row_pressed.bind(row))
	row.fill_changed.connect(_show_row_inks.bind(row))
	row.drag_started.connect(_on_row_drag_started.bind(row))
	row.moved.connect(_on_row_moved.bind(row))
	row.drag_ended.connect(_on_row_drag_ended.bind(row))
	eye.pressed.connect(_on_eye_pressed.bind(row))
	cross.pressed.connect(_on_cross_pressed.bind(row))
	_rows.append(row)
	_eyes[row] = eye
	_crosses[row] = cross


func _make_button(hint: String) -> UiIconButton:
	var button: UiIconButton = ICON_BUTTON.instantiate()
	button.kind = UiPressable.Kind.BARE
	button.size_step = UiScalesConfig.ControlSize.SM
	button.hint = hint
	return button


func _make_picture(picture: Texture2D, picture_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = picture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = picture_size
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _remove_row(row: UiListRow) -> void:
	_rows.erase(row)
	_eyes.erase(row)
	_crosses.erase(row)
	_hidden.erase(row)
	_tiles.erase(row)
	_grips.erase(row)
	_row_box.remove_child(row)
	row.queue_free()


func _on_row_pressed(row: UiListRow) -> void:
	layer_picked.emit(_rows.find(row))


func _on_row_drag_started(row: UiListRow) -> void:
	_drag_from = _rows.find(row)


func _on_row_moved(by: int, row: UiListRow) -> void:
	_move_row(row, _rows.find(row) + by)


func _on_row_drag_ended(is_kept: bool, row: UiListRow) -> void:
	var from: int = _drag_from
	_drag_from = -1
	if from < 0:
		return
	var to: int = _rows.find(row)
	if not is_kept:
		_move_row(row, from)
	elif to != from:
		layer_moved.emit(from, to - from)


func _move_row(row: UiListRow, to: int) -> void:
	var from: int = _rows.find(row)
	to = clampi(to, 0, _rows.size() - 1)
	if to == from:
		return
	_rows.remove_at(from)
	_rows.insert(to, row)
	_row_box.move_child(row, to)


func _show_inks() -> void:
	for row: UiListRow in _rows:
		_show_row_inks(row)


## Draws the tile of the picked layer in the main ink and the others faint, and what is
## on a row that fills with the ink in the inverse by as much.
func _show_row_inks(row: UiListRow) -> void:
	var fill: float = row.get_fill()
	var role: StringName = UiThemeConfig.INK_MAIN if row == _picked else UiThemeConfig.INK_FAINT
	_tiles[row].self_modulate = _ink_on(role, fill)
	_grips[row].self_modulate = _ink_on(UiThemeConfig.INK_QUIET, fill)
	_eyes[row].on_ink = fill
	_crosses[row].on_ink = fill


## Returns the ink named [param role] over something [param fill] filled with the ink:
## the inverse, as solid as the ink was.
func _ink_on(role: StringName, fill: float) -> Color:
	var ink: Color = UiThemeConfig.ink_in(self, role)
	var inverse: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_INVERSE)
	return ink.lerp(Color(inverse, ink.a), fill)


func _on_eye_pressed(row: UiListRow) -> void:
	_hidden[row] = not _hidden[row]
	_eyes[row].icon = EYE_OFF if _hidden[row] else EYE
	layer_shown_changed.emit(_rows.find(row), not _hidden[row])


func _on_cross_pressed(row: UiListRow) -> void:
	layer_remove_requested.emit(_rows.find(row))
