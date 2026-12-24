class_name UiRoot
extends Control
## The root of a piece of UI. It builds the Godot theme everything under it is drawn with,
## from the UI theme, the player's settings and what the UI is over, and builds it again
## when any of them changes. Labels and components under it only read that theme. ARC-20,
## ARC-21, PLAT-11.

## The look of the UI.
@export var ui_theme: UiThemeConfig:
	set(value):
		_listen_to(ui_theme, false)
		ui_theme = value
		_listen_to(ui_theme, true)
		_build()
## What the player adjusted.
@export var settings: UiSettings:
	set(value):
		_listen_to(settings, false)
		settings = value
		_listen_to(settings, true)
		_build()
## The colour the UI is over, which picks the inks that read on it.
@export var background: Color = Color.BLACK:
	set(value):
		var is_same_side: bool = (
			ui_theme != null and _scheme_over(value) == _scheme_over(background)
		)
		background = value
		if not is_same_side:
			_build()


func _init() -> void:
	# The root may cover the screen and is not touched itself: what is under it, and the
	# game's own input, still get the finger.
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build()


func _build() -> void:
	if ui_theme == null or settings == null or not is_node_ready():
		return
	theme = _theme_over(background)


## Returns the theme for what is over [param colour], such as a card that keeps its own
## colours over every background.
func _theme_over(colour: Color) -> Theme:
	return ui_theme.build_theme(settings, _scheme_over(colour))


func _scheme_over(colour: Color) -> UiColourSchemeConfig:
	return ui_theme.scheme_for(colour)


## Builds again when [param source] changes, or no longer.
func _listen_to(source: Resource, is_on: bool) -> void:
	if source == null:
		return
	if is_on and not source.changed.is_connected(_build):
		source.changed.connect(_build)
	elif not is_on and source.changed.is_connected(_build):
		source.changed.disconnect(_build)
