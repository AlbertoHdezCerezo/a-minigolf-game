class_name LevelEditorLayerStack
extends VBoxContainer
## The layers of the level in the editor's HUD, the highest at the top: a row each with
## a tile seen from the side, white for the picked layer and faint for the others, its
## name, a pencil that names it, an eye that shows or hides it, a grip and a cross that
## removes it, between a button that adds a layer above them and one that adds a layer
## below. A layer with no name shows its height. Under the pointer a row fills with the
## ink, and all that is on it turns to the inverse. A press on a row picks its layer,
## and a drag puts it in another place. While a layer is named, a line takes the place
## of its name, with a tick that keeps it and a cross that gives it up. The last layer
## cannot be removed. A layer that comes in among those shown opens up in its place, and
## one that goes closes up. A row is as wide as its name needs. It
## shows the layers it is told and asks for what the person does. While a row is dragged
## it moves the row itself, so the finger keeps it, and says where the layer went once
## the finger lifts; a drag that is called off puts the row back. ARC-21.

## The person picked the layer at [param index] of the layers shown.
signal layer_picked(index: int)
## The person asked for a new layer, above the others or below them.
signal layer_add_requested(is_above: bool)
## The person asked to remove the layer at [param index].
signal layer_remove_requested(index: int)
## The person showed or hid the layer at [param index].
signal layer_shown_changed(index: int, is_shown: bool)
## The person typed another name for the layer at [param index].
signal layer_name_typed(index: int, text: String)
## The person dragged the layer at [param index] up, [param by] below zero, or down, by
## that many places.
signal layer_moved(index: int, by: int)

const ROW: PackedScene = preload("res://lib/ui/components/ui_list_row.tscn")
const ICON_BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")
const FIELD: PackedScene = preload("res://lib/ui/components/ui_text_field.tscn")
const EYE: Texture2D = preload("res://scenes/core/editor/level_editor_hud/icons/eye.svg")
const EYE_OFF: Texture2D = preload("res://scenes/core/editor/level_editor_hud/icons/eye_off.svg")
const LAYER: Texture2D = preload("res://scenes/core/editor/level_editor_hud/icons/layer.svg")
const GRIP: Texture2D = preload("res://scenes/core/editor/level_editor_hud/icons/grip.svg")
const PENCIL: Texture2D = preload("res://assets/icons/ui/pencil.svg")
const CROSS: Texture2D = preload("res://lib/ui/components/icons/close.svg")
const CHECK: Texture2D = preload("res://lib/ui/components/icons/check.svg")
const ICON: Script = preload("res://lib/ui/components/ui_icon.gd")
## How large a layer's tile is drawn, the size it is drawn at so it is not stretched,
## and its grip.
const TILE_SIZE: Vector2 = Vector2(48.0, 24.0)
const GRIP_SIZE: Vector2 = Vector2(14.0, 14.0)
## How wide the line a layer is named in is, and how long its name can be.
const FIELD_WIDTH: float = 96.0
const NAME_LENGTH: int = 16


## A row of a layer and what is on it.
class Layer:
	extends RefCounted
	## What holds the row, and opens up when the layer comes in.
	var slot: Control
	var row: UiListRow
	var tile: TextureRect
	var grip: TextureRect
	var field: UiTextField
	var pencil: UiIconButton
	var eye: UiIconButton
	var cross: UiIconButton
	var keep: UiIconButton
	var give_up: UiIconButton
	var height: int = 0
	var title: String = ""
	var is_hidden: bool = false
	## How open its row is, from shut, 0, to open, 1, and what is opening or closing it.
	var open: float = 1.0
	var moving: Tween

	## Whether its name is being typed.
	func is_named() -> bool:
		return field.visible


## The layers shown, from the top.
var _layers: Array[Layer] = []
## The picked layer.
var _picked: Layer
## Where the row being dragged was when its drag began, or -1.
var _drag_from: int = -1

@onready var _row_box: VBoxContainer = %Rows
@onready var _add_above: UiIconButton = %AddAbove
@onready var _add_below: UiIconButton = %AddBelow


func _ready() -> void:
	_add_above.pressed.connect(layer_add_requested.emit.bind(true))
	_add_below.pressed.connect(layer_add_requested.emit.bind(false))


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		for layer: Layer in _layers:
			_show_inks(layer)


## Shows a row for each of [param heights], from the top, with the one at [param picked]
## picked, those at [param hidden] with their eye shut, and the name of each from
## [param names], or its height where it has none. One more layer than it showed, among
## the same ones, opens up where it comes in, and one fewer closes up where it was.
func show_layers(
	heights: PackedInt32Array,
	picked: int,
	hidden: PackedInt32Array = PackedInt32Array(),
	names: PackedStringArray = PackedStringArray()
) -> void:
	var came_in: int = _find_odd_one(heights, _heights())
	var went: int = _find_odd_one(_heights(), heights)
	var opening: Layer = null
	if came_in >= 0 and not _layers.is_empty():
		opening = _add_layer(came_in)
	elif went >= 0:
		_close_up(_layers[went])
	while _layers.size() < heights.size():
		_add_layer(_layers.size())
	while _layers.size() > heights.size():
		_remove_layer(_layers[-1])
	_picked = null
	for index: int in _layers.size():
		var layer: Layer = _layers[index]
		layer.height = heights[index]
		layer.title = str(heights[index])
		if index < names.size() and not names[index].is_empty():
			layer.title = names[index]
		if not layer.is_named():
			layer.row.title = layer.title
		if index == picked:
			_picked = layer
		layer.is_hidden = index in hidden
		layer.eye.icon = EYE_OFF if layer.is_hidden else EYE
		layer.cross.is_disabled = _layers.size() <= 1
		_show_inks(layer)
	if opening != null:
		# Once it has its name, so it opens as wide as it will be.
		_open_up(opening)


## Returns the row of the layer at [param index].
func get_row(index: int) -> UiListRow:
	return _layers[index].row


## Returns the tile of the layer at [param index].
func get_tile(index: int) -> TextureRect:
	return _layers[index].tile


## Returns the eye of the layer at [param index].
func get_eye(index: int) -> UiIconButton:
	return _layers[index].eye


## Returns the cross of the layer at [param index].
func get_cross(index: int) -> UiIconButton:
	return _layers[index].cross


## Returns the pencil of the layer at [param index].
func get_pencil(index: int) -> UiIconButton:
	return _layers[index].pencil


## Returns the line the layer at [param index] is named in.
func get_field(index: int) -> UiTextField:
	return _layers[index].field


## Returns what holds the row of the layer at [param index], and opens up as it comes in.
func get_slot(index: int) -> Control:
	return _layers[index].slot


func _heights() -> PackedInt32Array:
	var heights: PackedInt32Array = []
	for layer: Layer in _layers:
		heights.append(layer.height)
	return heights


## Returns where [param longer] has one more than [param shorter], or -1 when it is not
## the same heights with one more.
func _find_odd_one(longer: PackedInt32Array, shorter: PackedInt32Array) -> int:
	if longer.size() != shorter.size() + 1:
		return -1
	var at: int = 0
	while at < shorter.size() and shorter[at] == longer[at]:
		at += 1
	for index: int in range(at, shorter.size()):
		if shorter[index] != longer[index + 1]:
			return -1
	return at


func _add_layer(at: int) -> Layer:
	var layer := Layer.new()
	layer.slot = Control.new()
	layer.slot.clip_contents = true
	layer.slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.row = ROW.instantiate()
	layer.row.kind = UiPressable.Kind.BARE
	layer.row.is_draggable = true
	layer.row.size_step = UiScalesConfig.ControlSize.SM
	layer.row.hover_fill = 1.0
	layer.row.fits_title = true
	layer.slot.add_child(layer.row)
	layer.row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_row_box.add_child(layer.slot)
	if at < _layers.size():
		# Not its place in the list: a row that is closing up is still among them.
		_row_box.move_child(layer.slot, _layers[at].slot.get_index())
	layer.tile = _make_picture(LAYER, TILE_SIZE)
	layer.grip = _make_picture(GRIP, GRIP_SIZE)
	layer.grip.set_script(ICON)
	layer.field = FIELD.instantiate()
	layer.field.size_step = UiScalesConfig.ControlSize.SM
	layer.field.max_length = NAME_LENGTH
	layer.field.custom_minimum_size.x = FIELD_WIDTH
	layer.field.visible = false
	layer.pencil = _make_button(PENCIL, "editor.layers.rename")
	layer.eye = _make_button(EYE, "editor.layers.show_or_hide")
	layer.cross = _make_button(CROSS, "editor.layers.remove")
	layer.keep = _make_button(CHECK, "editor.rename.keep")
	layer.give_up = _make_button(CROSS, "editor.rename.keep_old")
	layer.keep.visible = false
	layer.give_up.visible = false
	layer.row.get_leading().add_child(layer.tile)
	layer.row.get_leading().add_child(layer.field)
	var behind: Array[Control] = [
		layer.pencil, layer.eye, layer.grip, layer.cross, layer.keep, layer.give_up
	]
	for control: Control in behind:
		layer.row.get_trailing().add_child(control)
	layer.field.add_companion(layer.keep)
	layer.field.add_companion(layer.give_up)
	_layers.insert(at, layer)
	_connect(layer)
	_fit(layer)
	return layer


func _connect(layer: Layer) -> void:
	layer.row.pressed.connect(_on_row_pressed.bind(layer))
	layer.row.fill_changed.connect(_show_inks.bind(layer))
	layer.row.minimum_size_changed.connect(_fit.bind(layer))
	layer.row.drag_started.connect(_on_row_drag_started.bind(layer))
	layer.row.moved.connect(_on_row_moved.bind(layer))
	layer.row.drag_ended.connect(_on_row_drag_ended.bind(layer))
	layer.pencil.pressed.connect(_show_named.bind(layer, true))
	layer.eye.pressed.connect(_on_eye_pressed.bind(layer))
	layer.cross.pressed.connect(_on_cross_pressed.bind(layer))
	layer.keep.pressed.connect(layer.field.keep)
	layer.give_up.pressed.connect(layer.field.give_up)
	layer.field.submitted.connect(_on_field_submitted.bind(layer))
	layer.field.cancelled.connect(_show_named.bind(layer, false))


func _make_button(picture: Texture2D, hint: String) -> UiIconButton:
	var button: UiIconButton = ICON_BUTTON.instantiate()
	button.kind = UiPressable.Kind.BARE
	button.size_step = UiScalesConfig.ControlSize.SM
	button.icon = picture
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


func _remove_layer(layer: Layer) -> void:
	_layers.erase(layer)
	_row_box.remove_child(layer.slot)
	layer.slot.queue_free()


## Gives the row's holder the room the row needs, as open as it is.
func _fit(layer: Layer) -> void:
	var wanted: Vector2 = layer.row.get_combined_minimum_size()
	layer.slot.custom_minimum_size = Vector2(wanted.x, wanted.y * layer.open)
	layer.slot.modulate.a = layer.open


## Opens the row of [param layer] up from nothing, in the time of the theme.
func _open_up(layer: Layer) -> void:
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if time <= 0.0:
		return
	_show_open(0.0, layer)
	layer.moving = layer.slot.create_tween()
	layer.moving.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	layer.moving.tween_method(_show_open.bind(layer), 0.0, 1.0, time)


## Takes [param layer] out of the layers and closes its row up to nothing from as open
## as it is, in the time of the theme, before it goes. It takes no press on its way out,
## and a name being typed in it is given up.
func _close_up(layer: Layer) -> void:
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if time <= 0.0:
		_remove_layer(layer)
		return
	_layers.erase(layer)
	if layer.is_named():
		layer.field.give_up()
	layer.row.is_disabled = true
	for button: UiIconButton in [layer.pencil, layer.eye, layer.cross]:
		button.is_disabled = true
	if layer.moving != null:
		layer.moving.kill()
	layer.moving = layer.slot.create_tween()
	layer.moving.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	layer.moving.tween_method(_show_open.bind(layer), layer.open, 0.0, time * layer.open)
	layer.moving.tween_callback(layer.slot.queue_free)


## Shows the row of [param layer] [param open] of its way from shut, 0, to open, 1.
func _show_open(open: float, layer: Layer) -> void:
	layer.open = open
	_fit(layer)


## Puts the line in place of the layer's name, with a tick and a cross, or the name back.
func _show_named(layer: Layer, is_named: bool) -> void:
	layer.field.visible = is_named
	layer.keep.visible = is_named
	layer.give_up.visible = is_named
	for control: Control in [layer.pencil, layer.eye, layer.grip, layer.cross]:
		control.visible = not is_named
	layer.row.title = "" if is_named else layer.title
	# The line is written in the ink: the row under it does not fill while it is typed.
	layer.row.hover_fill = 0.0 if is_named else 1.0
	if is_named:
		layer.field.text = layer.title
		layer.field.start_typing()


func _on_field_submitted(text: String, layer: Layer) -> void:
	_show_named(layer, false)
	var typed: String = text.strip_edges()
	var index: int = _layers.find(layer)
	# A layer that is gone has no name to say.
	if index < 0 or typed.is_empty() or typed == layer.title:
		return
	layer_name_typed.emit(index, typed)


func _on_row_pressed(layer: Layer) -> void:
	layer_picked.emit(_layers.find(layer))


func _on_row_drag_started(layer: Layer) -> void:
	_drag_from = _layers.find(layer)


func _on_row_moved(by: int, layer: Layer) -> void:
	_move(layer, _layers.find(layer) + by)


func _on_row_drag_ended(is_kept: bool, layer: Layer) -> void:
	var from: int = _drag_from
	_drag_from = -1
	if from < 0:
		return
	var to: int = _layers.find(layer)
	if not is_kept:
		_move(layer, from)
	elif to != from:
		layer_moved.emit(from, to - from)


func _move(layer: Layer, to: int) -> void:
	var from: int = _layers.find(layer)
	to = clampi(to, 0, _layers.size() - 1)
	if to == from:
		return
	var place: int = _layers[to].slot.get_index()
	_layers.remove_at(from)
	_layers.insert(to, layer)
	_row_box.move_child(layer.slot, place)


## Draws the tile of the picked layer in the main ink and the others faint, and what is
## on a row that fills with the ink in the inverse by as much.
func _show_inks(layer: Layer) -> void:
	var fill: float = layer.row.get_fill()
	var role: StringName = UiThemeConfig.INK_MAIN if layer == _picked else UiThemeConfig.INK_FAINT
	layer.tile.self_modulate = _ink_on(role, fill)
	layer.grip.self_modulate = _ink_on(UiThemeConfig.INK_QUIET, fill)
	for button: UiIconButton in [layer.pencil, layer.eye, layer.cross]:
		button.on_ink = fill


## Returns the ink named [param role] over something [param fill] filled with the ink:
## the inverse, as solid as the ink was.
func _ink_on(role: StringName, fill: float) -> Color:
	var ink: Color = UiThemeConfig.ink_in(self, role)
	var inverse: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_INVERSE)
	return ink.lerp(Color(inverse, ink.a), fill)


func _on_eye_pressed(layer: Layer) -> void:
	layer.is_hidden = not layer.is_hidden
	layer.eye.icon = EYE_OFF if layer.is_hidden else EYE
	layer_shown_changed.emit(_layers.find(layer), not layer.is_hidden)


func _on_cross_pressed(layer: Layer) -> void:
	layer_remove_requested.emit(_layers.find(layer))
