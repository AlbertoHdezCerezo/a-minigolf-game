class_name LevelEditorBiomePanel
extends MarginContainer
## The biome editor, in the left column of the screen under the biome's name: nothing behind
## it, only a line to type the name on, the biome's colours as a list of round swatches, the
## code and the hue, saturation and light of the colour picked, the biome's numbers as
## sliders, and Done and Delete. The colours and the numbers are read from the biome's own
## settings, so a new setting needs no change here. Every change is set on the biome at
## once; it asks for the biome to be saved a moment after the last change, and when it
## closes.

## A value of the biome changed.
signal changed
## The biome should be written to its file now.
signal save_wanted
## The person asked to delete the biome, and said they were sure.
signal delete_requested
signal closed

## What the three sliders of a colour change in it.
enum Channel { HUE, SATURATION, LIGHT }

## How long after the last change the biome is saved, in seconds.
const SAVE_DELAY: float = 0.4
const WIDTH: float = 200.0
const GAP: int = 10
const TOP: int = 4
const NAME_SIZE: Vector2 = Vector2(180.0, 26.0)
const NAME_FONT_SIZE: int = 13
## A colour's row: a round swatch and the colour's name.
const ROW_HEIGHT: float = 30.0
const ROW_GAP: int = 2
const ROW_FONT_SIZE: float = 12.5
const SWATCH_SIZE: float = 22.0
const SWATCH_GAP: float = 10.0
## How strong a row is that is neither picked nor under the pointer.
const ROW_STRENGTH: float = 0.8
## The ring round the swatch picked: the surface colour, then the ink.
const PICKED_RING: float = 2.0
## How many rows a list shows before it scrolls.
const ROWS_SHOWN: int = 6
## How far a list reaches to the left of the column, so a ring or a knob is not cut.
const BLEED: int = 8
## The room a list keeps at its right for the bar it scrolls with.
const SCROLLBAR_ROOM: int = 14
const CODE_HEIGHT: float = 28.0
const CODE_LINE_HEIGHT: float = 26.0
const CODE_SIZE: Vector2 = Vector2(66.0, 24.0)
const CODE_INSET: float = 2.0
const CODE_LENGTH: int = 7
## The code's typeface stands higher on its line than the words beside it: it is dropped
## this far to stand level with them.
const CODE_DROP: float = 1.0
const SLIDER_GAP: int = 4
const SLIDER_NAME_GAP: int = 10
const SLIDER_FONT_SIZE: float = 11.5
const SLIDERS_INSET: int = 2
const BUTTON_GAP: int = 8
const BUTTON_SIDE: float = 12.0
const DELETE_ICON_SIZE: float = 13.0
const HUE_STEPS: float = 360.0
const PERCENT: float = 100.0
## The colours along the hue slider.
const HUES: PackedColorArray = [
	Color.RED, Color.YELLOW, Color.GREEN, Color.CYAN, Color.BLUE, Color.MAGENTA, Color.RED
]
const QUESTION: String = "Delete this biome?\nThis cannot be undone."
const CODE_FONT_NAMES: PackedStringArray = [
	"Menlo", "SF Mono", "Consolas", "DejaVu Sans Mono", "monospace"
]
## Sections whose settings already say what they colour: their names stand alone.
const UNNAMED_SECTIONS: Array[StringName] = [&"palette"]
## Words of a setting's name that its row does not say.
const UNSAID_WORDS: PackedStringArray = ["color", "degrees"]
## Words spelt the way the rest of the editor spells them.
const SPELLINGS: Dictionary[String, String] = {"center": "centre"}

static var _not_code: RegEx = RegEx.create_from_string("[^0-9A-Fa-f#]")
static var _code_format: RegEx = RegEx.create_from_string("^#?[0-9A-Fa-f]{6}\\z")
static var _code_font: Font

var _biome: BiomeConfig
var _is_unsaved: bool = false
var _is_code_wrong: bool = false
## The colour picked: its row, the part of the biome it is in and its setting there.
var _picked_row: BaseButton
var _picked_part: EditableConfig
var _picked_setting: String = ""
## The hue, saturation and light of the colour picked, each from 0 to 1. They are kept
## here because a grey has no hue of its own to read back.
var _hsl: Vector3 = Vector3.ZERO
var _name: LineEdit
var _colors: BoxContainer
var _numbers: BoxContainer
## The scrolling window of each list of rows.
var _scrolls: Dictionary[BoxContainer, ScrollContainer] = {}
var _code: LineEdit
var _code_line: Control
var _sliders: Array[LevelEditorBiomeSlider] = []
## The part of the biome each number's slider changes.
var _number_parts: Dictionary[LevelEditorBiomeSlider, EditableConfig] = {}
var _question: Control
var _done: LevelEditorButton
var _delete: LevelEditorButton
var _sure: LevelEditorButton
var _cancel: LevelEditorButton
var _timer: Timer


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"margin_top", TOP)


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = SAVE_DELAY
	_timer.timeout.connect(_save)
	add_child(_timer)
	var column: BoxContainer = LevelEditorWidgets.box(true, GAP)
	column.custom_minimum_size.x = WIDTH
	add_child(column)
	_add_name(column)
	_colors = _add_list(column, &"Colours", ROW_GAP, WIDTH)
	_add_code(column)
	_add_sliders(column)
	_add_buttons(column)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _biome != null:
		_show_numbers()


## The name of the setting [param setting_name] of the biome's [param section], in plain
## words: "Sky centre" for the sky's center_color, "Floor top" for the palette's
## floor_top_color.
static func name_of(section: StringName, setting_name: String) -> String:
	var words: PackedStringArray = []
	if section not in UNNAMED_SECTIONS:
		words.append(String(section))
	for word: String in setting_name.split("_", false):
		if word not in UNSAID_WORDS:
			var spelt: String = SPELLINGS.get(word, word)
			words.append(spelt)
	var text: String = " ".join(words)
	return text.left(1).to_upper() + text.substr(1)


## The colour with hue, saturation and light [param hsl], each from 0 to 1.
static func from_hsl(hsl: Vector3) -> Color:
	var value: float = hsl.z + hsl.y * minf(hsl.z, 1.0 - hsl.z)
	var saturation: float = 0.0 if is_zero_approx(value) else 2.0 * (1.0 - hsl.z / value)
	return Color.from_hsv(hsl.x, saturation, value)


## The hue, saturation and light of [param color], each from 0 to 1.
static func to_hsl(color: Color) -> Vector3:
	var light: float = color.v * (1.0 - color.s * 0.5)
	var room: float = minf(light, 1.0 - light)
	var saturation: float = 0.0 if is_zero_approx(room) else (color.v - light) / room
	return Vector3(color.h, saturation, light)


## How wide [param text] is at [param font_size], which can be half a pixel.
static func width_of(text: String, font_size: float) -> float:
	var doubled: int = roundi(font_size * 2.0)
	var font: Font = LevelEditorLook.font()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, doubled).x * 0.5


## Draws [param text] on [param canvas] from [param at], the left end of its middle line.
## The design sheet sizes some words by half a pixel, which a font cannot be: they are
## drawn at twice the size and half the scale, and stay sharp.
static func draw_words(
	canvas: CanvasItem, at: Vector2, text: String, font_size: float, color: Color
) -> void:
	var doubled: int = roundi(font_size * 2.0)
	var font: Font = LevelEditorLook.font()
	var rise: float = (font.get_ascent(doubled) - font.get_descent(doubled)) * 0.25
	var sharpness: float = canvas.get_viewport().get_oversampling() * 0.5
	canvas.draw_set_transform(Vector2(at.x, at.y + rise), 0.0, Vector2(0.5, 0.5))
	canvas.draw_string(
		font,
		Vector2.ZERO,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		doubled,
		color,
		TextServer.JUSTIFICATION_NONE,
		TextServer.DIRECTION_AUTO,
		TextServer.ORIENTATION_HORIZONTAL,
		sharpness
	)
	canvas.draw_set_transform(Vector2.ZERO)


## Opens the editor on [param biome], whose values it changes.
func open_panel(biome: BiomeConfig) -> void:
	_biome = biome
	_is_unsaved = false
	_show_asking(false)
	_name.text = biome.resource_name
	_picked_row = null
	_picked_part = null
	_number_parts.clear()
	for rows: BoxContainer in [_colors, _numbers]:
		for child: Node in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
	for section: StringName in BiomeFile.SECTIONS:
		var part: EditableConfig = biome.get(section)
		if part == null:
			continue
		for setting: Dictionary in part.get_editable_properties():
			_add_row(section, part, setting)
	_fit_list(_colors, ROW_HEIGHT, ROW_GAP)
	_fit_list(_numbers, LevelEditorBiomeSlider.HEIGHT, SLIDER_GAP)
	visible = true
	if _colors.get_child_count() > 0:
		_pick(_colors.get_child(0) as BaseButton)
	else:
		_show_numbers()


## Closes the editor, after asking for changes not yet saved to be saved.
func close_panel() -> void:
	if not visible:
		return
	_save()
	visible = false
	_biome = null
	closed.emit()


## Picks the colour [param setting_name] of the biome's [param section], the one the code
## and the three sliders change, and brings its row into sight.
func pick_color(section: StringName, setting_name: String) -> void:
	var row: BaseButton = _colors.get_node_or_null("%s_%s" % [section, setting_name])
	if row != null:
		_pick(row)
		# The rows of a list just filled are not laid out yet: wait for that.
		_bring_into_sight.call_deferred(row)


## The colour picked, or black when none is.
func get_picked_color() -> Color:
	if _picked_part == null:
		return Color.BLACK
	return _picked_part.get(_picked_setting)


## Sets the colour picked to [param color], on the biome and in the editor.
func set_picked_color(color: Color) -> void:
	if _picked_part != null:
		_hsl = to_hsl(color)
		_set_color(color, true)


func _add_name(column: BoxContainer) -> void:
	_name = LevelEditorWidgets.field("Name the biome")
	_name.name = &"Name"
	_name.max_length = BiomeFile.MAX_NAME_LENGTH
	_name.custom_minimum_size = NAME_SIZE + Vector2(0.0, LevelEditorLook.OUTLINE)
	_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# The words sit above the underline, with no room at their sides.
	var plain := StyleBoxEmpty.new()
	plain.content_margin_bottom = LevelEditorLook.OUTLINE
	for state: StringName in [&"normal", &"focus"]:
		_name.add_theme_stylebox_override(state, plain)
	_name.add_theme_font_override(&"font", LevelEditorLook.font())
	_name.add_theme_font_size_override(&"font_size", NAME_FONT_SIZE)
	_name.text_changed.connect(_on_name_changed)
	_name.text_submitted.connect(_name.release_focus.unbind(1))
	column.add_child(_name)


## A list of rows that scrolls when it is long. It reaches a little to the left of the
## column, so the ring of a picked swatch and the knob of a slider are not cut.
func _add_list(parent: Control, list_name: StringName, gap: int, width: float) -> BoxContainer:
	var holder := MarginContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	holder.add_theme_constant_override(&"margin_left", -BLEED)
	parent.add_child(holder)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = width + BLEED if width > 0.0 else 0.0
	holder.add_child(scroll)
	var inside := MarginContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override(&"margin_left", BLEED)
	inside.add_theme_constant_override(&"margin_right", SCROLLBAR_ROOM)
	scroll.add_child(inside)
	var rows: BoxContainer = LevelEditorWidgets.box(true, gap)
	rows.name = list_name
	inside.add_child(rows)
	_scrolls[rows] = scroll
	return rows


## Makes the list of [param rows] as high as the rows it shows at once.
func _fit_list(rows: BoxContainer, row_height: float, gap: int) -> void:
	var scroll: ScrollContainer = _scrolls[rows]
	var shown: int = mini(rows.get_child_count(), ROWS_SHOWN)
	scroll.custom_minimum_size.y = shown * row_height + maxi(shown - 1, 0) * gap
	(scroll.get_parent() as Control).visible = shown > 0


## The code of the colour picked: the word, then a line to type the code on after its #.
func _add_code(column: BoxContainer) -> void:
	var row: BoxContainer = LevelEditorWidgets.box(false, BUTTON_GAP)
	row.name = &"CodeRow"
	row.custom_minimum_size.y = CODE_HEIGHT
	column.add_child(row)
	row.add_child(_words("Code", ROW_FONT_SIZE, LevelEditorLook.NOTE))
	_code_line = MarginContainer.new()
	_code_line.name = &"CodeLine"
	_code_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_code_line.custom_minimum_size.y = CODE_LINE_HEIGHT + LevelEditorLook.OUTLINE
	_code_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_code_line.add_theme_constant_override(&"margin_bottom", ceili(LevelEditorLook.OUTLINE))
	_code_line.draw.connect(_draw_code_line)
	row.add_child(_code_line)
	var line: BoxContainer = LevelEditorWidgets.box(false, 0)
	_code_line.add_child(line)
	line.add_child(_words("#", ROW_FONT_SIZE, LevelEditorLook.HINT))
	# The code is typed at twice its size and shown at half, for its half pixel.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = CODE_SIZE + Vector2(CODE_INSET, 0.0)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(holder)
	_code = LevelEditorWidgets.field("", false)
	_code.name = &"Code"
	_code.max_length = CODE_LENGTH
	_code.custom_minimum_size = Vector2.ZERO
	_code.size = holder.custom_minimum_size * 2.0
	_code.position.y = CODE_DROP
	_code.scale = Vector2(0.5, 0.5)
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = CODE_INSET * 2.0
	for state: StringName in [&"normal", &"focus"]:
		_code.add_theme_stylebox_override(state, plain)
	_code.add_theme_font_override(&"font", _get_code_font())
	_code.add_theme_font_size_override(&"font_size", roundi(ROW_FONT_SIZE * 2.0))
	_code.add_theme_constant_override(&"caret_width", 2)
	_code.text_changed.connect(_on_code_changed)
	_code.text_submitted.connect(_code.release_focus.unbind(1))
	holder.add_child(_code)


## The sliders: hue, saturation and light of the colour picked, then the biome's numbers.
func _add_sliders(column: BoxContainer) -> void:
	var holder := MarginContainer.new()
	holder.name = &"Sliders"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override(&"margin_left", SLIDERS_INSET)
	column.add_child(holder)
	var rows: BoxContainer = LevelEditorWidgets.box(true, SLIDER_GAP)
	holder.add_child(rows)
	var limits: Dictionary[Channel, float] = {
		Channel.HUE: HUE_STEPS, Channel.SATURATION: PERCENT, Channel.LIGHT: PERCENT
	}
	var names: Dictionary[Channel, String] = {
		Channel.HUE: "Hue", Channel.SATURATION: "Saturation", Channel.LIGHT: "Light"
	}
	for channel: Channel in limits:
		var slider := LevelEditorBiomeSlider.new()
		slider.name = names[channel]
		slider.max_value = limits[channel]
		slider.step = 1.0
		slider.value_changed.connect(_on_channel_changed.bind(channel))
		slider.grabbed.connect(_show_code)
		_sliders.append(slider)
		rows.add_child(_slider_row(names[channel] + "Row", slider, names[channel]))
	_sliders[Channel.HUE].track = HUES
	_numbers = _add_list(rows, &"Numbers", SLIDER_GAP, 0.0)


func _slider_row(row_name: String, slider: LevelEditorBiomeSlider, text: String) -> BoxContainer:
	var row: BoxContainer = LevelEditorWidgets.box(false, SLIDER_NAME_GAP)
	row.name = row_name
	row.add_child(slider)
	row.add_child(_words(text, SLIDER_FONT_SIZE))
	return row


## Done and Delete, and in their place the question Delete asks first.
func _add_buttons(column: BoxContainer) -> void:
	var holder := MarginContainer.new()
	holder.name = &"Buttons"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override(&"margin_top", TOP)
	column.add_child(holder)
	var rows: BoxContainer = LevelEditorWidgets.box(true, BUTTON_GAP)
	holder.add_child(rows)
	_question = _words(QUESTION, ROW_FONT_SIZE)
	_question.name = &"Question"
	rows.add_child(_question)
	var row: BoxContainer = LevelEditorWidgets.box(false, BUTTON_GAP)
	rows.add_child(row)
	_done = _button(row, &"Done", "Done", "Close the biome editor")
	_done.look = LevelEditorButton.Look.INK
	_done.pressed.connect(close_panel)
	_delete = LevelEditorWidgets.pill("Delete", "Delete this biome", LevelEditorIcons.ERASE)
	_delete.name = &"Delete"
	_delete.icon_size = DELETE_ICON_SIZE
	_delete.pressed.connect(_show_asking.bind(true))
	row.add_child(_delete)
	_sure = _button(row, &"Sure", "Delete", "Delete this biome for good")
	_sure.toggle_mode = true
	_sure.on_color = LevelEditorLook.REMOVE
	_sure.pressed.connect(_on_sure_pressed)
	_cancel = _button(row, &"Cancel", "Cancel", "Keep this biome")
	_cancel.pressed.connect(_show_asking.bind(false))
	_show_asking(false)


func _button(
	row: BoxContainer, button_name: StringName, text: String, hint: String
) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.pill(text, hint)
	button.name = button_name
	button.side = BUTTON_SIDE
	row.add_child(button)
	return button


## Words at [param font_size], which can be half a pixel, in the ink at [param strength].
func _words(text: String, font_size: float, strength: float = 1.0) -> Control:
	var words := Control.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lines: PackedStringArray = text.split("\n")
	var line_height: float = ceilf(font_size * 1.3)
	var width: float = 0.0
	for line: String in lines:
		width = maxf(width, width_of(line, font_size))
	words.custom_minimum_size = Vector2(ceilf(width), line_height * lines.size())
	words.draw.connect(
		func() -> void:
			var ink: Color = LevelEditorLook.ink_of(words)
			for index: int in lines.size():
				var at := Vector2(0.0, line_height * (index + 0.5))
				draw_words(words, at, lines[index], font_size, Color(ink, strength))
	)
	return words


## Adds the row of [param setting] of [param part]: a colour to the colours, a number to
## the numbers. A setting of another kind, and the name of a group, have no row.
func _add_row(section: StringName, part: EditableConfig, setting: Dictionary) -> void:
	var setting_name: String = setting["name"]
	var usage: int = setting["usage"]
	var type: int = setting["type"]
	if usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) != 0:
		return
	if type == TYPE_COLOR:
		_colors.add_child(_color_row(section, part, setting_name))
	elif type == TYPE_FLOAT:
		_numbers.add_child(_number_row(section, part, setting))


func _color_row(section: StringName, part: EditableConfig, setting_name: String) -> BaseButton:
	var row := BaseButton.new()
	row.name = "%s_%s" % [section, setting_name]
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.modulate.a = ROW_STRENGTH
	var text: String = name_of(section, setting_name)
	var width: float = SWATCH_SIZE + SWATCH_GAP + width_of(text, ROW_FONT_SIZE)
	row.custom_minimum_size = Vector2(ceilf(width), ROW_HEIGHT)
	row.set_meta(&"part", part)
	row.set_meta(&"setting", setting_name)
	row.draw.connect(_draw_color_row.bind(row, text))
	row.pressed.connect(_pick.bind(row))
	row.mouse_entered.connect(_show_row.bind(row, true))
	row.mouse_exited.connect(_show_row.bind(row, false))
	return row


func _draw_color_row(row: BaseButton, text: String) -> void:
	var ink: Color = LevelEditorLook.ink_of(row)
	var middle: float = row.size.y * 0.5
	var centre := Vector2(SWATCH_SIZE * 0.5, middle)
	var radius: float = SWATCH_SIZE * 0.5
	var part: EditableConfig = row.get_meta(&"part")
	var setting_name: String = row.get_meta(&"setting")
	var color: Color = part.get(setting_name)
	row.draw_circle(centre, radius, Color(color, 1.0), true, -1.0, true)
	if row == _picked_row:
		var surface: Color = LevelEditorLook.surface_of(row)
		var inner: float = radius + PICKED_RING * 0.5
		row.draw_arc(centre, inner, 0.0, TAU, 48, surface, PICKED_RING, true)
		row.draw_arc(centre, inner + PICKED_RING, 0.0, TAU, 48, ink, PICKED_RING, true)
	else:
		var ring: float = radius + LevelEditorLook.OUTLINE * 0.5
		row.draw_arc(centre, ring, 0.0, TAU, 48, ink, LevelEditorLook.OUTLINE, true)
	draw_words(row, Vector2(SWATCH_SIZE + SWATCH_GAP, middle), text, ROW_FONT_SIZE, ink)


## Picks the colour of [param row]: the code and the three sliders change it from now on.
func _pick(row: BaseButton) -> void:
	var before: BaseButton = _picked_row
	_picked_row = row
	_picked_part = row.get_meta(&"part")
	_picked_setting = row.get_meta(&"setting")
	_hsl = to_hsl(get_picked_color())
	if before != null and before != row:
		_show_row(before, before.is_hovered())
	_show_row(row, true)
	_show_picked(true)


## Scrolls the colours until [param row] shows, unless the list was filled again since.
func _bring_into_sight(row: BaseButton) -> void:
	if _colors.is_ancestor_of(row):
		_scrolls[_colors].ensure_control_visible(row)


## A row is at full strength when it is picked or under the pointer.
func _show_row(row: BaseButton, is_under_pointer: bool) -> void:
	row.modulate.a = 1.0 if is_under_pointer or row == _picked_row else ROW_STRENGTH
	row.queue_redraw()


func _number_row(section: StringName, part: EditableConfig, setting: Dictionary) -> Control:
	var setting_name: String = setting["name"]
	var hint: String = setting["hint_string"]
	var limits: PackedStringArray = hint.split(",")
	var slider := LevelEditorBiomeSlider.new()
	slider.name = &"Slider"
	if setting["hint"] == PROPERTY_HINT_RANGE and limits.size() >= 2:
		slider.min_value = limits[0].to_float()
		slider.max_value = limits[1].to_float()
		slider.step = limits[2].to_float() if limits.size() > 2 else 0.01
	else:
		slider.min_value = -100.0
		slider.max_value = 100.0
		slider.step = 0.01
	var unit: String = ""
	for extra: String in limits.slice(3):
		unit = extra.trim_prefix("suffix:") if extra.begins_with("suffix:") else unit
	var value: float = part.get(setting_name)
	slider.set_value_no_signal(value)
	slider.tooltip_text = String.num(slider.value, 2) + unit
	slider.value_changed.connect(_on_number_changed.bind(slider, part, setting_name, unit))
	_number_parts[slider] = part
	var text: String = name_of(section, setting_name)
	return _slider_row("%s_%s" % [section, setting_name], slider, text)


## Shows the colour picked on its row, its three sliders and, when [param shows_code], as
## its code. The numbers' sliders follow, for one of them may fade into this colour.
func _show_picked(shows_code: bool) -> void:
	var color: Color = get_picked_color()
	var hue: Vector3 = Vector3(_hsl.x, 1.0, 0.5)
	_sliders[Channel.HUE].set_value_no_signal(_hsl.x * HUE_STEPS)
	_sliders[Channel.HUE].knob = from_hsl(hue)
	_sliders[Channel.SATURATION].set_value_no_signal(_hsl.y * PERCENT)
	_sliders[Channel.SATURATION].track = [
		from_hsl(Vector3(_hsl.x, 0.0, _hsl.z)), from_hsl(Vector3(_hsl.x, 1.0, _hsl.z))
	]
	_sliders[Channel.SATURATION].knob = color
	_sliders[Channel.LIGHT].set_value_no_signal(_hsl.z * PERCENT)
	_sliders[Channel.LIGHT].track = [
		Color.BLACK, from_hsl(Vector3(_hsl.x, _hsl.y, 0.5)), Color.WHITE
	]
	_sliders[Channel.LIGHT].knob = color
	if _picked_row != null:
		_picked_row.queue_redraw()
	if shows_code:
		_show_code()
	_show_numbers()


## Shows the code of the colour picked, in place of what was typed.
func _show_code() -> void:
	_code.text = get_picked_color().to_html(false).to_upper()
	_is_code_wrong = false
	_code_line.queue_redraw()


## A number's slider fades into the first colour of its part of the biome, as the fog's
## does into the fog, or into the ink when its part has no colour.
func _show_numbers() -> void:
	for slider: LevelEditorBiomeSlider in _number_parts:
		var tint: Color = LevelEditorLook.ink_of(self)
		var part: EditableConfig = _number_parts[slider]
		for setting: Dictionary in part.get_editable_properties():
			var setting_name: String = setting["name"]
			if setting["type"] == TYPE_COLOR:
				tint = part.get(setting_name)
				break
		slider.track = [Color(tint, 0.0), Color(tint, 1.0)]
		slider.knob = tint


## The line under the code turns red while what is typed is not a colour.
func _draw_code_line() -> void:
	var ink: Color = LevelEditorLook.ink_of(_code_line)
	var y: float = _code_line.size.y - LevelEditorLook.OUTLINE * 0.5
	_code_line.draw_line(
		Vector2(0.0, y),
		Vector2(_code_line.size.x, y),
		LevelEditorLook.REMOVE if _is_code_wrong else ink,
		LevelEditorLook.OUTLINE
	)


func _set_color(color: Color, shows_code: bool) -> void:
	_picked_part.set_value(_picked_setting, color)
	_show_picked(shows_code)
	_on_changed()


func _show_asking(is_asking: bool) -> void:
	_question.visible = is_asking
	_sure.visible = is_asking
	_cancel.visible = is_asking
	_done.visible = not is_asking
	_delete.visible = not is_asking
	# The pill that deletes is filled with red: it is kept on, which draws it so.
	_sure.set_pressed_no_signal(true)


func _get_code_font() -> Font:
	if _code_font == null:
		var made := SystemFont.new()
		made.font_names = CODE_FONT_NAMES
		made.font_weight = LevelEditorLook.SEMIBOLD
		_code_font = made
	return _code_font


func _on_channel_changed(value: float, channel: Channel) -> void:
	if _picked_part == null:
		return
	_hsl[channel] = value / (HUE_STEPS if channel == Channel.HUE else PERCENT)
	_set_color(from_hsl(_hsl), true)


func _on_code_changed(text: String) -> void:
	var typed: String = _not_code.sub(text, "", true).to_upper()
	if typed != text:
		var column: int = _code.caret_column - (text.length() - typed.length())
		_code.text = typed
		_code.caret_column = clampi(column, 0, typed.length())
	_is_code_wrong = _code_format.search(typed) == null
	_code_line.queue_redraw()
	if not _is_code_wrong and _picked_part != null:
		var color: Color = Color.html(typed)
		_hsl = to_hsl(color)
		_set_color(color, false)


func _on_number_changed(
	value: float,
	slider: LevelEditorBiomeSlider,
	part: EditableConfig,
	setting_name: String,
	unit: String
) -> void:
	part.set_value(setting_name, value)
	slider.tooltip_text = String.num(value, 2) + unit
	_on_changed()


func _on_changed() -> void:
	_is_unsaved = true
	_timer.start()
	changed.emit()


func _on_name_changed(text: String) -> void:
	if _biome != null:
		_biome.resource_name = text.strip_edges()
		_on_changed()


func _on_sure_pressed() -> void:
	_sure.set_pressed_no_signal(true)
	delete_requested.emit()


func _save() -> void:
	_timer.stop()
	if _is_unsaved:
		_is_unsaved = false
		save_wanted.emit()
