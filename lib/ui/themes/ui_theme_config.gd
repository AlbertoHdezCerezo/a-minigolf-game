class_name UiThemeConfig
extends EditableConfig
## The look of a UI, in three layers: the scales it is measured in, the roles that say what a
## text or a colour is for, and the surfaces its panels are made of. A UI asks for a role and
## never holds a value of its own, so one change here reaches all of it. The player's
## settings scale what it gives and never change it. It sends changed when any part of it
## changes. ARC-20, ART-01, PLAT-11.

## The text role of a screen's heading: the name of its Label variation in the built theme.
const TITLE: StringName = &"Title"
## The text role of a line to read.
const BODY: StringName = &"Body"
## The text role of a number that changes.
const NUMERIC: StringName = &"Numeric"
## The text role of a small note.
const CAPTION: StringName = &"Caption"
## Every text role.
const TEXT_ROLES: Array[StringName] = [TITLE, BODY, NUMERIC, CAPTION]

## The type of the built theme the text roles are variations of.
const LABEL: StringName = &"Label"
## The names a Godot theme gives a label's font, its size and its colour.
const FONT: StringName = &"font"
const FONT_SIZE: StringName = &"font_size"
const FONT_COLOR: StringName = &"font_color"
## The type of the built theme a panel takes its surface from, and its variation for a card.
const PANEL: StringName = &"UiPanel"
const CARD: StringName = &"UiCard"
## Its variation for a control: a button, a field, a chip.
const CONTROL: StringName = &"UiControl"
## Its variation for what opens over the rest: a tip, a menu, a row of a list.
const POPUP: StringName = &"UiPopup"
## The names the built theme gives the heights of a control, under CONTROL.
const HEIGHT_SM: StringName = &"height_sm"
const HEIGHT_MD: StringName = &"height_md"
const HEIGHT_LG: StringName = &"height_lg"
## The names of the control heights, by step of the control sizes.
const HEIGHTS: Array[StringName] = [HEIGHT_SM, HEIGHT_MD, HEIGHT_LG]
## The names the built theme gives a surface's colours and measures.
const BACKGROUND: StringName = &"background"
const BORDER: StringName = &"border"
## The width of a surface's border is kept in hundredths of a pixel: a theme holds whole
## numbers, and a border can be a pixel and a half wide.
const BORDER_WIDTH: StringName = &"border_width"
const BORDER_WIDTH_UNITS: float = 100.0
const CORNER_RADIUS: StringName = &"corner_radius"
const PADDING_X: StringName = &"padding_x"
const PADDING_Y: StringName = &"padding_y"
## The type of the built theme that holds the inks, and the name of each.
const INK: StringName = &"UiInk"
const INK_MAIN: StringName = &"main"
const INK_QUIET: StringName = &"quiet"
const INK_FAINT: StringName = &"faint"
const INK_ACCENT: StringName = &"accent"
const INK_INVERSE: StringName = &"inverse"
const INK_HOVER: StringName = &"hover"
const INK_DANGER: StringName = &"danger"
const INK_POSITIVE: StringName = &"positive"
## The type of the built theme that holds what the player set, and the name of each: 1 is
## yes and 0 is no.
const SETTINGS: StringName = &"UiSettings"
const HAS_KEYBOARD: StringName = &"has_keyboard"
## The type of the built theme that holds the times, in milliseconds, and the name of each.
const MOTION: StringName = &"UiMotion"
const MOTION_FAST: StringName = &"fast"
const MOTION_NORMAL: StringName = &"normal"
const MOTION_SLOW: StringName = &"slow"
## The axis of a variable font that sets its weight.
const WEIGHT_AXIS: String = "wght"
## The feature of a font that makes its digits all as wide.
const EVEN_DIGITS_FEATURE: String = "tnum"

## The steps every size, space, radius and time is taken from.
@export var scales: UiScalesConfig:
	set(value):
		scales = _follow(scales, value) as UiScalesConfig

@export_group("Text")
## The heading of a screen.
@export var title: UiTextRoleConfig:
	set(value):
		title = _follow(title, value) as UiTextRoleConfig
## A line to read.
@export var body: UiTextRoleConfig:
	set(value):
		body = _follow(body, value) as UiTextRoleConfig
## A number that changes: a counter, a time.
@export var numeric: UiTextRoleConfig:
	set(value):
		numeric = _follow(numeric, value) as UiTextRoleConfig
## A small note beside something else.
@export var caption: UiTextRoleConfig:
	set(value):
		caption = _follow(caption, value) as UiTextRoleConfig

@export_group("Colour")
## The colours over a dark background.
@export var on_dark: UiColourSchemeConfig:
	set(value):
		on_dark = _follow(on_dark, value) as UiColourSchemeConfig
## The colours over a light background.
@export var on_light: UiColourSchemeConfig:
	set(value):
		on_light = _follow(on_light, value) as UiColourSchemeConfig
## A background brighter than this is a light one.
@export_range(0.0, 1.0, 0.01) var light_background_luminance: float = 0.5

@export_group("Surface")
## The surface of small things: a pill, a button.
@export var panel: UiSurfaceConfig:
	set(value):
		panel = _follow(panel, value) as UiSurfaceConfig
## The surface of a card or a list.
@export var card: UiSurfaceConfig:
	set(value):
		card = _follow(card, value) as UiSurfaceConfig
## The surface of a control: a button, a field, a chip.
@export var control: UiSurfaceConfig:
	set(value):
		control = _follow(control, value) as UiSurfaceConfig
## The surface of what opens over the rest: a tip, a menu, a row of a list.
@export var popup: UiSurfaceConfig:
	set(value):
		popup = _follow(popup, value) as UiSurfaceConfig


## Returns the time named [param step], one of the MOTION names, in the theme
## [param node] is drawn with, in seconds: none when the player asks for less motion.
static func duration_in(node: Control, step: StringName) -> float:
	return node.get_theme_constant(step, MOTION) / 1000.0


## Returns the height of a control of [param step] in the theme [param node] is drawn
## with, in pixels.
static func control_height_in(node: Control, step: UiScalesConfig.ControlSize) -> float:
	return node.get_theme_constant(HEIGHTS[step], CONTROL)


## Returns how wide the border of [param surface] is in the theme [param node] is drawn
## with, in pixels: of a control, unless another surface is named.
static func border_width_in(node: Control, surface: StringName = CONTROL) -> float:
	return node.get_theme_constant(BORDER_WIDTH, surface) / BORDER_WIDTH_UNITS


## Returns the colour named [param role], one of the INK names, in the theme [param node]
## is drawn with.
static func ink_in(node: Control, role: StringName) -> Color:
	return node.get_theme_color(role, INK)


## Whether the device has a keyboard, in the theme [param node] is drawn with.
static func has_keyboard_in(node: Control) -> bool:
	return node.get_theme_constant(HAS_KEYBOARD, SETTINGS) != 0


## Returns the colours that read over [param background].
func scheme_for(background: Color) -> UiColourSchemeConfig:
	return on_light if background.get_luminance() > light_background_luminance else on_dark


## Returns the text role named [param role], one of [constant TEXT_ROLES]. A name that is
## not one of them, or a role the theme was left without, is an error and gives null.
func _text_role(role: StringName) -> UiTextRoleConfig:
	var look: UiTextRoleConfig = null
	match role:
		TITLE:
			look = title
		BODY:
			look = body
		NUMERIC:
			look = numeric
		CAPTION:
			look = caption
	if look == null:
		push_error("%s has no text role '%s'." % [get_display_name(), role])
	return look


## Returns the Godot theme to give a UI's root, for a player with [param settings] and over
## the background of [param scheme]. It holds one Label variation for each text role, so a
## label only names its role, and a label that names none is written as the body; the
## surface of a panel and of a card; the inks; and the times, which are none when the
## player asks for less motion. A theme left without its scales, its colours, a role or a
## surface is an error, and what is missing is left out. Build it again when this theme or
## the settings change. It also holds the surface of a control and of what opens over the
## rest, the heights of a control, and whether the device has a keyboard.
func build_theme(settings: UiSettings, scheme: UiColourSchemeConfig) -> Theme:
	var theme := Theme.new()
	if not _has_scales():
		return theme
	if scheme == null:
		push_error("%s has no colours for this background." % get_display_name())
		return theme
	for role: StringName in TEXT_ROLES:
		var look: UiTextRoleConfig = _text_role(role)
		if look == null:
			continue
		theme.set_type_variation(role, LABEL)
		_write(theme, role, look, settings, scheme)
		if role == BODY:
			_write(theme, LABEL, look, settings, scheme)
			theme.default_font = theme.get_font(FONT, LABEL)
			theme.default_font_size = theme.get_font_size(FONT_SIZE, LABEL)
	_write_surface(theme, PANEL, panel, scheme)
	theme.set_type_variation(CARD, PANEL)
	_write_surface(theme, CARD, card, scheme)
	theme.set_type_variation(CONTROL, PANEL)
	_write_surface(theme, CONTROL, control, scheme)
	theme.set_type_variation(POPUP, PANEL)
	_write_surface(theme, POPUP, popup, scheme)
	theme.set_constant(HEIGHT_SM, CONTROL, scales.control_size(UiScalesConfig.ControlSize.SM))
	theme.set_constant(HEIGHT_MD, CONTROL, scales.control_size(UiScalesConfig.ControlSize.MD))
	theme.set_constant(HEIGHT_LG, CONTROL, scales.control_size(UiScalesConfig.ControlSize.LG))
	theme.set_color(INK_MAIN, INK, scheme.ink)
	theme.set_color(INK_QUIET, INK, scheme.ink_quiet)
	theme.set_color(INK_FAINT, INK, scheme.ink_faint)
	theme.set_color(INK_ACCENT, INK, scheme.accent)
	theme.set_color(INK_INVERSE, INK, scheme.ink_inverse)
	theme.set_color(INK_HOVER, INK, scheme.hover)
	theme.set_color(INK_DANGER, INK, scheme.danger)
	theme.set_color(INK_POSITIVE, INK, scheme.positive)
	theme.set_constant(HAS_KEYBOARD, SETTINGS, 1 if settings.has_keyboard else 0)
	var steps: Dictionary[StringName, UiScalesConfig.Duration] = {
		MOTION_FAST: UiScalesConfig.Duration.FAST,
		MOTION_NORMAL: UiScalesConfig.Duration.NORMAL,
		MOTION_SLOW: UiScalesConfig.Duration.SLOW,
	}
	for step: StringName in steps:
		var time: float = 0.0 if settings.reduces_motion else scales.duration(steps[step])
		theme.set_constant(step, MOTION, roundi(time * 1000.0))
	return theme


## Gives [param type] of [param theme] the colours and measures of [param surface].
func _write_surface(
	theme: Theme, type: StringName, surface: UiSurfaceConfig, scheme: UiColourSchemeConfig
) -> void:
	if surface == null:
		push_error("%s has no surface '%s'." % [get_display_name(), type])
		return
	theme.set_color(BACKGROUND, type, surface.background_in(scheme))
	theme.set_color(BORDER, type, surface.border_in(scheme))
	theme.set_constant(BORDER_WIDTH, type, roundi(surface.border_width * BORDER_WIDTH_UNITS))
	theme.set_constant(CORNER_RADIUS, type, roundi(scales.radius(surface.radius)))
	theme.set_constant(PADDING_X, type, scales.space(surface.padding_x))
	theme.set_constant(PADDING_Y, type, scales.space(surface.padding_y))


## Gives [param type] of [param theme] the font, size and ink of [param look].
func _write(
	theme: Theme,
	type: StringName,
	look: UiTextRoleConfig,
	settings: UiSettings,
	scheme: UiColourSchemeConfig
) -> void:
	theme.set_font(FONT, type, _font_of(look))
	theme.set_font_size(FONT_SIZE, type, _text_size_of(look, settings))
	theme.set_color(FONT_COLOR, type, scheme.ink_of(look.ink))


func _has_scales() -> bool:
	if scales == null:
		push_error("%s has no scales." % get_display_name())
	return scales != null


func _text_size_of(look: UiTextRoleConfig, settings: UiSettings) -> int:
	return roundi(scales.text_size(look.size) * settings.text_scale)


func _font_of(look: UiTextRoleConfig) -> Font:
	var server: TextServer = TextServerManager.get_primary_interface()
	var font := FontVariation.new()
	font.base_font = scales.font
	font.variation_opentype = {server.name_to_tag(WEIGHT_AXIS): look.weight}
	font.spacing_glyph = look.tracking
	if look.has_even_digits:
		font.opentype_features = {server.name_to_tag(EVEN_DIGITS_FEATURE): 1}
	return font


## Passes on the changes of [param next], a part that takes the place of [param previous]
## in one field, and says the theme changed. A part another field still holds stays
## listened to.
func _follow(previous: EditableConfig, next: EditableConfig) -> EditableConfig:
	var parts: Array[EditableConfig] = [
		scales, title, body, numeric, caption, on_dark, on_light, panel, card, control, popup
	]
	# The field being set still holds the part it lets go of.
	var is_shared: bool = parts.count(previous) > 1
	if previous != null and not is_shared and previous.changed.is_connected(emit_changed):
		previous.changed.disconnect(emit_changed)
	if next != null and not next.changed.is_connected(emit_changed):
		next.changed.connect(emit_changed)
	emit_changed()
	return next
