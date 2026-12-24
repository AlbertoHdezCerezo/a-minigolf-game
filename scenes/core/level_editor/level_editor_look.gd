@abstract class_name LevelEditorLook
## How the level editor looks, as its design sheet gives it: one ink for every control, word
## and icon, a surface colour taken from the biome behind them, a red for what is removed
## or wrong, a green for what is ready, and one typeface in a few sizes. It makes the theme
## the editor's controls read their colours and their type from, so a change of biome is a
## change of theme.

## The ink over a dark sky, and over a light one.
const INK: Color = Color.WHITE
const DARK_INK: Color = Color("#23222d")
## Erase previews, errors and the mark of changes not saved.
const REMOVE: Color = Color("#F2542D")
## The mark of what is ready.
const OK: Color = Color("#8FD694")
## The dark glass of a window over the editor, and the surface colour inside it.
const GLASS: Color = Color(0.031, 0.031, 0.047, 0.55)
const GLASS_SURFACE: Color = Color("#1b1a22")
## What lies behind a window, dimmed.
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.2)

## How strong the ink is for notes, for key hints and slider tracks, for what cannot be
## used and for the fill under the pointer.
const NOTE: float = 0.75
const HINT: float = 0.6
const DISABLED: float = 0.3
const HOVER: float = 0.18
const PLACEHOLDER: float = 0.5

## The sizes of the type: a level's name, group titles, controls, notes and labels on the
## grid.
const TITLE_SIZE: int = 15
const HEADING_SIZE: int = 13
const CONTROL_SIZE: int = 12
const NOTE_SIZE: int = 11
const CHIP_SIZE: int = 10
const WINDOW_TITLE_SIZE: int = 24

## The width of every outline.
const OUTLINE: float = 1.5

## The typeface: Inter, shipped with the game.
const INTER: FontFile = preload("res://assets/fonts/inter/InterVariable.ttf")
## The name of the font's weight axis, as OpenType spells it.
const WEIGHT_AXIS: String = "wght"
const FALLBACK_FONT_NAMES: PackedStringArray = [
	".AppleSystemUIFont", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif"
]
const MEDIUM: int = 500
const SEMIBOLD: int = 600
const BOLD: int = 700

## The theme type the editor's own colours and fonts are kept under.
const TYPE: StringName = &"LevelEditor"
## Kinds of label, by their name in the theme.
const TITLE: StringName = &"EditorTitle"
const HEADING: StringName = &"EditorHeading"
const NOTE_LABEL: StringName = &"EditorNote"
const CHIP: StringName = &"EditorChip"
const WINDOW_TITLE: StringName = &"EditorWindowTitle"

## How light a sky is before the ink turns dark.
const LIGHT_SKY: float = 0.62
const SLIDER_KNOB: float = 12.0
const SLIDER_TRACK: float = 2.0
const SCROLLBAR_WIDTH: float = 6.0
## The track of a scroll bar that always shows.
const SCROLLBAR_TRACK: Color = Color(0.5, 0.5, 0.5, 0.3)
const TOOLTIP_RADIUS: int = 6

static var _fonts: Dictionary[int, Font] = {}


## The ink that reads on [param sky], the colour behind the controls.
static func ink_over(sky: Color) -> Color:
	return DARK_INK if sky.get_luminance() > LIGHT_SKY else INK


## How much [param one] stands out from [param other], as a contrast ratio: 1 for the same
## colour, 21 for black on white.
static func contrast(one: Color, other: Color) -> float:
	var lighter: float = maxf(_light_of(one), _light_of(other))
	var darker: float = minf(_light_of(one), _light_of(other))
	return (lighter + 0.05) / (darker + 0.05)


## The editor's typeface at [param weight]: Inter, shipped with the game, with the system's
## own typeface behind it for the signs Inter has not got.
static func font(weight: int = SEMIBOLD) -> Font:
	if not _fonts.has(weight):
		var behind := SystemFont.new()
		behind.font_names = FALLBACK_FONT_NAMES
		behind.font_weight = weight
		var made := FontVariation.new()
		made.base_font = INTER
		var axis: int = TextServerManager.get_primary_interface().name_to_tag(WEIGHT_AXIS)
		made.variation_opentype = {axis: weight}
		made.fallbacks = [behind]
		_fonts[weight] = made
	return _fonts[weight]


## The theme of controls drawn in [param ink] over [param surface].
static func theme(ink: Color, surface: Color) -> Theme:
	var made := Theme.new()
	made.default_font = font()
	made.default_font_size = CONTROL_SIZE
	made.set_color(&"ink", TYPE, ink)
	made.set_color(&"surface", TYPE, surface)
	made.set_font(&"medium", TYPE, font(MEDIUM))
	made.set_font(&"bold", TYPE, font(BOLD))
	_add_labels(made, ink)
	_add_line_edit(made, ink)
	_add_slider(made, ink)
	_add_scrollbar(made, ink)
	_add_tooltip(made, ink, surface)
	return made


## The ink of the theme [param control] is under, or white outside the editor.
static func ink_of(control: Control) -> Color:
	if control.has_theme_color(&"ink", TYPE):
		return control.get_theme_color(&"ink", TYPE)
	return INK


## The surface colour of the theme [param control] is under.
static func surface_of(control: Control) -> Color:
	if control.has_theme_color(&"surface", TYPE):
		return control.get_theme_color(&"surface", TYPE)
	return GLASS_SURFACE


## The typeface for notes and key hints under [param control]'s theme.
static func medium_of(control: Control) -> Font:
	if control.has_theme_font(&"medium", TYPE):
		return control.get_theme_font(&"medium", TYPE)
	return font(MEDIUM)


static func _light_of(color: Color) -> float:
	var linear: Color = color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


static func _add_labels(made: Theme, ink: Color) -> void:
	made.set_color(&"font_color", &"Label", ink)
	made.set_font_size(&"font_size", &"Label", CONTROL_SIZE)
	var kinds: Dictionary[StringName, int] = {
		TITLE: TITLE_SIZE,
		HEADING: HEADING_SIZE,
		NOTE_LABEL: NOTE_SIZE,
		CHIP: CHIP_SIZE,
		WINDOW_TITLE: WINDOW_TITLE_SIZE,
	}
	for kind: StringName in kinds:
		made.set_type_variation(kind, &"Label")
		made.set_font_size(&"font_size", kind, kinds[kind])
		made.set_color(&"font_color", kind, ink)
	made.set_font(&"font", NOTE_LABEL, font(MEDIUM))
	made.set_color(&"font_color", NOTE_LABEL, Color(ink, NOTE))
	made.set_font(&"font", WINDOW_TITLE, font(BOLD))


## A line to type in has no box: its underline is drawn by the control that makes it.
static func _add_line_edit(made: Theme, ink: Color) -> void:
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 2.0
	plain.content_margin_right = 2.0
	for state: StringName in [&"normal", &"focus", &"read_only"]:
		made.set_stylebox(state, &"LineEdit", plain)
	made.set_font_size(&"font_size", &"LineEdit", HEADING_SIZE)
	made.set_font(&"font", &"LineEdit", font(MEDIUM))
	made.set_color(&"font_color", &"LineEdit", ink)
	made.set_color(&"font_selected_color", &"LineEdit", ink)
	made.set_color(&"font_placeholder_color", &"LineEdit", Color(ink, PLACEHOLDER))
	made.set_color(&"caret_color", &"LineEdit", ink)
	made.set_color(&"selection_color", &"LineEdit", Color(ink, DISABLED))


## A slider is a thin track with a round knob.
static func _add_slider(made: Theme, ink: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(ink, HINT)
	track.content_margin_top = SLIDER_TRACK * 0.5
	track.content_margin_bottom = SLIDER_TRACK * 0.5
	track.set_corner_radius_all(1)
	made.set_stylebox(&"slider", &"HSlider", track)
	for part: StringName in [&"grabber_area", &"grabber_area_highlight"]:
		made.set_stylebox(part, &"HSlider", StyleBoxEmpty.new())
	var knob: Texture2D = LevelEditorIcons.dot(SLIDER_KNOB, ink)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		made.set_icon(state, &"HSlider", knob)
	made.set_constant(&"center_grabber", &"HSlider", 1)


static func _add_scrollbar(made: Theme, ink: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.5, 0.5, 0.5, 0.25)
	track.content_margin_left = SCROLLBAR_WIDTH * 0.5
	track.content_margin_right = SCROLLBAR_WIDTH * 0.5
	track.set_corner_radius_all(roundi(SCROLLBAR_WIDTH * 0.5))
	made.set_stylebox(&"scroll", &"VScrollBar", track)
	made.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	var strengths: Dictionary[StringName, float] = {
		&"grabber": HINT, &"grabber_highlight": NOTE, &"grabber_pressed": 1.0
	}
	for state: StringName in strengths:
		var grabber := StyleBoxFlat.new()
		grabber.bg_color = Color(ink, strengths[state])
		grabber.set_corner_radius_all(roundi(SCROLLBAR_WIDTH * 0.5))
		made.set_stylebox(state, &"VScrollBar", grabber)


## A tooltip is a small tag in the ink, with words in the surface colour.
static func _add_tooltip(made: Theme, ink: Color, surface: Color) -> void:
	var tag := StyleBoxFlat.new()
	tag.bg_color = ink
	tag.set_corner_radius_all(TOOLTIP_RADIUS)
	tag.content_margin_left = 8.0
	tag.content_margin_right = 8.0
	tag.content_margin_top = 4.0
	tag.content_margin_bottom = 4.0
	made.set_stylebox(&"panel", &"TooltipPanel", tag)
	made.set_color(&"font_color", &"TooltipLabel", surface)
	made.set_font_size(&"font_size", &"TooltipLabel", NOTE_SIZE)
	made.set_font(&"font", &"TooltipLabel", font())
