class_name LevelEditorBiomePicker
extends VBoxContainer
## The biome the level is shown in, at the top left of the editor: a round swatch of its sky
## and its name. A click opens the list of the other biomes, with New biome after them. A
## biome of the person's own has an Edit biome pill under it. It only asks: the editor's
## loop picks, makes and changes biomes.

## The biome at [param index] of the biomes shown was picked.
signal biome_picked(index: int)
signal new_requested
signal edit_requested

const ROW_HEIGHT: float = 28.0
const SWATCH_SIZE: float = 22.0
const SWATCH_GAP: float = 10.0
const FONT_SIZE: int = 14
const CHEVRON_SIZE: float = 12.0
const NEW_BIOME: String = "New biome"
## How much lighter the top of a swatch is, and how much darker its bottom.
const SWATCH_SHADE: float = 0.35

var _labels: PackedStringArray = []
## The sky of each biome, as its top, centre and bottom colours.
var _skies: Array[PackedColorArray] = []
var _picked: int = -1
var _can_change: bool = false
var _is_open: bool = false
## What is shown, to leave the rows alone when nothing changed.
var _shown: Array = []


func _init() -> void:
	add_theme_constant_override(&"separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lists the biomes by [param labels], each with the colours of its sky in [param skies],
## with the one at [param picked] chosen. [param can_change] says the chosen one is the
## person's own, which Edit biome changes.
func show_biomes(
	labels: PackedStringArray, skies: Array[PackedColorArray], picked: int, can_change: bool
) -> void:
	var shown: Array = [labels, skies, picked, can_change]
	if shown == _shown:
		return  # a drag asks again and again with the same list
	_shown = shown
	_labels = labels
	_skies = skies
	_picked = picked
	_can_change = can_change
	_refill()


## Opens or closes the list of biomes.
func set_open(is_open: bool) -> void:
	if _is_open != is_open:
		_is_open = is_open
		_refill()


func is_open() -> bool:
	return _is_open


func _refill() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var picked_label: String = _labels[_picked] if _picked >= 0 and _picked < _labels.size() else ""
	var head: BaseButton = _row(&"Picked", picked_label, _sky_of(_picked), true)
	head.tooltip_text = "The biome the level is shown in"
	head.pressed.connect(func() -> void: set_open(not _is_open))
	add_child(head)
	if _is_open:
		for index: int in _labels.size():
			if index == _picked:
				continue
			var row: BaseButton = _row("Biome%d" % index, _labels[index], _sky_of(index), false)
			row.pressed.connect(_on_row_pressed.bind(index))
			add_child(row)
		var new_row: BaseButton = _row(&"New", NEW_BIOME, PackedColorArray(), false)
		new_row.pressed.connect(_on_new_pressed)
		add_child(new_row)
	if _can_change:
		var edit: LevelEditorButton = LevelEditorWidgets.pill(
			"Edit biome", "Change the colours of this biome", LevelEditorIcons.EDIT, true
		)
		edit.name = &"Edit"
		edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		edit.pressed.connect(edit_requested.emit)
		add_child(edit)


func _row(row_name: StringName, text: String, sky: PackedColorArray, is_head: bool) -> BaseButton:
	var row := BaseButton.new()
	row.name = row_name
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.set_meta(&"text", text)
	var font: Font = (
		LevelEditorLook.font() if is_head else LevelEditorLook.font(LevelEditorLook.MEDIUM)
	)
	var width: float = SWATCH_SIZE + SWATCH_GAP
	width += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	if is_head:
		width += SWATCH_GAP + CHEVRON_SIZE
	row.custom_minimum_size = Vector2(ceilf(width), ROW_HEIGHT)
	row.draw.connect(_draw_row.bind(row, text, sky, font, is_head))
	return row


func _draw_row(
	row: BaseButton, text: String, sky: PackedColorArray, font: Font, is_head: bool
) -> void:
	var ink: Color = LevelEditorLook.ink_of(row)
	var middle: float = row.size.y * 0.5
	var centre := Vector2(SWATCH_SIZE * 0.5, middle)
	if sky.is_empty():
		var plus: Texture2D = LevelEditorIcons.texture(LevelEditorIcons.PLUS)
		row.draw_texture_rect(
			plus, Rect2(centre - Vector2.ONE * 6.0, Vector2.ONE * 12.0), false, ink
		)
	else:
		draw_swatch(row, centre, SWATCH_SIZE * 0.5, sky)
	row.draw_arc(centre, SWATCH_SIZE * 0.5, 0.0, TAU, 48, ink, LevelEditorLook.OUTLINE, true)
	var baseline: float = roundf(
		middle + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	)
	var x: float = SWATCH_SIZE + SWATCH_GAP
	row.draw_string(
		font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, ink
	)
	if is_head:
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x + SWATCH_GAP
		var chevron: Texture2D = LevelEditorIcons.texture(LevelEditorIcons.CHEVRON)
		var corner := Vector2(x, roundf(middle - CHEVRON_SIZE * 0.5))
		row.draw_texture_rect(chevron, Rect2(corner, Vector2.ONE * CHEVRON_SIZE), false, ink)


## Draws a round swatch of a sky on [param canvas]: its centre colour, lighter at the top
## and darker at the bottom, the way the sky fades.
static func draw_swatch(
	canvas: CanvasItem, centre: Vector2, radius: float, sky: PackedColorArray
) -> void:
	var middle: Color = sky[1] if sky.size() > 1 else sky[0]
	var top: Color = middle.lerp(Color.WHITE, SWATCH_SHADE)
	var bottom: Color = (sky[2] if sky.size() > 2 else middle).lerp(Color.BLACK, SWATCH_SHADE)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for step: int in 32:
		var angle: float = TAU * step / 32.0
		var at := Vector2(cos(angle), sin(angle))
		points.append(centre + at * radius)
		# 0 at the top of the swatch, 1 at its bottom: the centre colour sits a little
		# above the middle.
		var height: float = at.y * 0.5 + 0.5
		if height < 0.45:
			colors.append(top.lerp(middle, height / 0.45))
		else:
			colors.append(middle.lerp(bottom, (height - 0.45) / 0.55))
	canvas.draw_polygon(points, colors)


func _sky_of(index: int) -> PackedColorArray:
	if index >= 0 and index < _skies.size():
		return _skies[index]
	return PackedColorArray([Color.GRAY])


func _on_row_pressed(index: int) -> void:
	_is_open = false
	biome_picked.emit(index)
	_refill()


func _on_new_pressed() -> void:
	_is_open = false
	new_requested.emit()
	_refill()
