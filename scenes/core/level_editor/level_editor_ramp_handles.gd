class_name LevelEditorRampHandles
extends BoxContainer
## What floats over a flexible ramp in the level editor: three round buttons for how it
## bends, how it climbs and how wide it is, each opening one slider under them, and one that
## removes it. It shows a ramp and says what the person asks for; the Ramp tool changes the
## level.

## The slider was taken hold of: what it says until it is let go is one change.
signal tune_started
## The ramp shown should be as [param ramp]: the open slider moved.
signal tuned(ramp: LevelRamp)
## The slider was let go, or went away while it was held.
signal tune_ended
## The ramp shown should be removed: its button was pressed.
signal remove_requested

## How the ramp bends.
const CURVE: StringName = &"curve"
## How it climbs.
const SLOPE: StringName = &"slope"
## How wide it is.
const WIDTH: StringName = &"width"
## The names on the three buttons, in their order.
const NAMES: Dictionary[StringName, String] = {
	CURVE: "Curvature",
	SLOPE: "Inclination",
	WIDTH: "Width",
}
const _ICONS: Dictionary[StringName, StringName] = {
	CURVE: LevelEditorIcons.CURVE,
	SLOPE: LevelEditorIcons.SLOPE,
	WIDTH: LevelEditorIcons.WIDTH,
}
## The longest words a slider says: its label is as wide as the widest of them, so the
## controls keep their size, and the slider its place, while it is dragged.
const _LONGEST_WORDS: Array[String] = [
	"Curvature 100%", "Eased ends 100%", "Even slope", "Width 16.75 tiles"
]
## A slope under this is called even.
const EVEN_SLOPE: float = 0.15
const BUTTON_SIZE: float = 30.0
const BUTTON_GAP: int = 6
const ROW_GAP: int = 8
const PILL_HEIGHT: float = 26.0
const SLIDER_WIDTH: float = 112.0
const LABEL_WIDTH: float = 96.0

## What the slider changes, or an empty name when no slider is open.
var property: StringName = CURVE:
	set(value):
		property = value
		_refresh()

var _ramp: LevelRamp = LevelRamp.new()
var _buttons: Dictionary[StringName, LevelEditorButton] = {}
var _pill: PanelContainer
var _slider: HSlider
var _label: Label
var _is_held: bool = false


func _init() -> void:
	vertical = true
	alignment = BoxContainer.ALIGNMENT_CENTER
	# A click between the buttons, or beside the slider, is not a click on the level.
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_on_visibility_changed)
	tree_exiting.connect(_on_drag_ended)
	add_theme_constant_override(&"separation", ROW_GAP)
	var row: BoxContainer = LevelEditorWidgets.box(false, BUTTON_GAP)
	row.name = &"Buttons"
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(row)
	for which: StringName in NAMES:
		var button: LevelEditorButton = _round(_ICONS[which], NAMES[which])
		button.name = NAMES[which]
		button.toggle_mode = true
		button.toggled.connect(_on_button_toggled.bind(which))
		_buttons[which] = button
		row.add_child(button)
	var remove: LevelEditorButton = _round(LevelEditorIcons.DELETE, "Remove ramp")
	remove.name = &"Remove"
	remove.pressed.connect(func() -> void: remove_requested.emit())
	row.add_child(remove)
	_add_pill()
	_refresh()


## How far along its slider [param which] of [param ramp] is, from 0 to 1.
static func share_of(ramp: LevelRamp, which: StringName) -> float:
	match which:
		CURVE:
			return ramp.curve / LevelRamp.MAX_CURVE
		SLOPE:
			return ramp.slope
		_:
			var room: float = ramp.widest() - LevelRamp.MIN_WIDTH
			return (ramp.width - LevelRamp.MIN_WIDTH) / room if room > 0.0 else 1.0


## A copy of [param ramp] with [param which] set [param share] of the way along its slider.
static func with_share(ramp: LevelRamp, which: StringName, share: float) -> LevelRamp:
	var tuned: LevelRamp = ramp.duplicate()
	match which:
		CURVE:
			tuned.curve = snappedf(share * LevelRamp.MAX_CURVE, 0.01)
		SLOPE:
			tuned.slope = snappedf(share, 0.01)
		WIDTH:
			tuned.width = lerpf(LevelRamp.MIN_WIDTH, ramp.widest(), share)
	tuned.tidy()
	return tuned


## What the slider of [param which] says about [param ramp]: "Curvature 50%".
static func words_of(ramp: LevelRamp, which: StringName) -> String:
	match which:
		CURVE:
			return "Curvature %d%%" % roundi(ramp.curve / LevelRamp.MAX_CURVE * 100.0)
		SLOPE:
			if ramp.slope < EVEN_SLOPE:
				return "Even slope"
			return "Eased ends %d%%" % roundi(ramp.slope * 100.0)
		WIDTH:
			return "Width %s tiles" % String.num(ramp.width, 2)
		_:
			return ""


## Shows [param ramp]: the slider and its words say how it is tuned.
func show_ramp(ramp: LevelRamp) -> void:
	_ramp = ramp.duplicate()
	_refresh()


func _round(icon: StringName, hint: String) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.round_button(
		icon, hint, BUTTON_SIZE, LevelEditorButton.Look.SURFACE
	)
	button.icon_size = 16.0
	return button


func _add_pill() -> void:
	_pill = PanelContainer.new()
	_pill.name = &"Slider"
	var inside := StyleBoxEmpty.new()
	inside.content_margin_left = 12.0
	inside.content_margin_right = 10.0
	_pill.add_theme_stylebox_override(&"panel", inside)
	_pill.custom_minimum_size.y = PILL_HEIGHT
	_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pill.draw.connect(_draw_pill)
	var row: BoxContainer = LevelEditorWidgets.box(false, 10)
	_pill.add_child(row)
	_slider = LevelEditorWidgets.slider(SLIDER_WIDTH)
	_slider.name = &"Value"
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.01
	_slider.custom_minimum_size.y = PILL_HEIGHT - 2.0
	_slider.drag_started.connect(_on_drag_started)
	_slider.value_changed.connect(_on_slider_value_changed)
	_slider.drag_ended.connect(func(_has_changed: bool) -> void: _on_drag_ended())
	row.add_child(_slider)
	_label = LevelEditorWidgets.label("")
	_label.name = &"Words"
	var font: Font = _label.get_theme_font(&"font")
	var font_size: int = _label.get_theme_font_size(&"font_size")
	var widest: float = LABEL_WIDTH
	for words: String in _LONGEST_WORDS:
		widest = maxf(widest, ceilf(font.get_string_size(words, 0, -1.0, font_size).x))
	_label.custom_minimum_size.x = widest
	row.add_child(_label)
	add_child(_pill)


## The slider stands on the surface colour, so it reads over the level.
func _draw_pill() -> void:
	var shape := StyleBoxFlat.new()
	shape.bg_color = LevelEditorLook.surface_of(_pill)
	shape.set_corner_radius_all(roundi(PILL_HEIGHT * 0.5))
	shape.anti_aliasing = true
	_pill.draw_style_box(shape, Rect2(Vector2.ZERO, _pill.size))


func _refresh() -> void:
	if _pill == null:
		return
	for which: StringName in _buttons:
		_buttons[which].set_pressed_no_signal(which == property)
	_pill.visible = NAMES.has(property)
	if _pill.visible:
		_slider.tooltip_text = NAMES[property]
		_slider.set_value_no_signal(share_of(_ramp, property))
		_label.text = words_of(_ramp, property)


## One slider is always open: the button of the open one stays down.
func _on_button_toggled(_is_on: bool, which: StringName) -> void:
	property = which


func _on_drag_started() -> void:
	_is_held = true
	tune_started.emit()


func _on_drag_ended() -> void:
	if _is_held:
		_is_held = false
		tune_ended.emit()


## A slider that is hidden while it is held never says it was let go: said here. The
## same is said when the handles leave the tree.
func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_on_drag_ended()


func _on_slider_value_changed(share: float) -> void:
	if not NAMES.has(property):
		return
	_ramp = with_share(_ramp, property, share)
	_label.text = words_of(_ramp, property)
	tuned.emit(_ramp.duplicate())
