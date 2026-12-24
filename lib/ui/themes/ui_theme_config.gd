class_name UiThemeConfig
extends EditableConfig
## The look of a UI, in three layers: the scales it is measured in, the roles that say what a
## text or a colour is for, and the surfaces its glass is made of. A UI asks for a role and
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
## The glass of small things: a pill, a button.
@export var panel: UiSurfaceConfig:
	set(value):
		panel = _follow(panel, value) as UiSurfaceConfig
## The glass of a card or a list.
@export var card: UiSurfaceConfig:
	set(value):
		card = _follow(card, value) as UiSurfaceConfig


## Returns the colours that read over [param background].
func scheme_for(background: Color) -> UiColourSchemeConfig:
	return on_light if background.get_luminance() > light_background_luminance else on_dark


## Returns the text role named [param role], one of [constant TEXT_ROLES]. A name that is
## not one of them, or a role the theme was left without, is an error and gives null.
func text_role(role: StringName) -> UiTextRoleConfig:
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


## Returns the size of the text of [param role] for a player with [param settings], in
## pixels.
func text_size_of(role: StringName, settings: UiSettings) -> int:
	var look: UiTextRoleConfig = text_role(role)
	if look == null or not _has_scales():
		return 0
	return _text_size_of(look, settings)


## Returns the font the text of [param role] is written in: the scales' font at the role's
## weight, spacing and digits.
func font_of(role: StringName) -> Font:
	var look: UiTextRoleConfig = text_role(role)
	if look == null or not _has_scales():
		return null
	return _font_of(look)


## Returns the time of [param step] for a player with [param settings], in seconds: none
## when they ask for less motion.
func duration_of(step: UiScalesConfig.Duration, settings: UiSettings) -> float:
	if settings.reduces_motion or not _has_scales():
		return 0.0
	return scales.duration(step)


## Returns the Godot theme to give a UI's root, for a player with [param settings] and over
## the background of [param scheme]: one Label variation for each text role, so a label only
## names its role. A label that names none is written as the body. A theme left without its
## scales or without a role is an error, and what is missing is left out. Build it again
## when this theme or the settings change.
func build_theme(settings: UiSettings, scheme: UiColourSchemeConfig) -> Theme:
	var theme := Theme.new()
	if not _has_scales():
		return theme
	for role: StringName in TEXT_ROLES:
		var look: UiTextRoleConfig = text_role(role)
		if look == null:
			continue
		theme.set_type_variation(role, LABEL)
		_write(theme, role, look, settings, scheme)
		if role == BODY:
			_write(theme, LABEL, look, settings, scheme)
			theme.default_font = theme.get_font(FONT, LABEL)
			theme.default_font_size = theme.get_font_size(FONT_SIZE, LABEL)
	return theme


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
		scales, title, body, numeric, caption, on_dark, on_light, panel, card
	]
	# The field being set still holds the part it lets go of.
	var is_shared: bool = parts.count(previous) > 1
	if previous != null and not is_shared and previous.changed.is_connected(emit_changed):
		previous.changed.disconnect(emit_changed)
	if next != null and not next.changed.is_connected(emit_changed):
		next.changed.connect(emit_changed)
	emit_changed()
	return next
