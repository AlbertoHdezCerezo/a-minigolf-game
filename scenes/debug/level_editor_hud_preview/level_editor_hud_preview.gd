extends Control
## The level editor's HUD over a sky, filled with what a level would give it, to look at
## and to press: nothing listens to what it asks. Debug only.

const CHOICE: PackedScene = preload("res://lib/ui/components/ui_choice.tscn")
const ICONS: String = "res://scenes/core/level_editor_hud/icons/"
const TOOLS: PackedStringArray = ["tool_tile", "tool_area", "tool_ramp", "tool_move"]
const TOOL_HINTS: PackedStringArray = ["Tiles", "Areas", "Ramps", "Move"]
const TOOL_KEYS: PackedStringArray = ["1", "2", "3", "4"]
## The top and the bottom of the sky of each biome of the scene.
const SKIES: Array[Array] = [
	[Color(0.45, 0.72, 0.85), Color(0.85, 0.93, 0.7)],
	[Color(0.95, 0.6, 0.35), Color(0.98, 0.85, 0.6)],
	[Color(0.11, 0.13, 0.22), Color(0.2, 0.23, 0.36)],
]
const TOOL_OPTIONS: PackedStringArray = ["Draw", "Erase", "Walls"]

@onready var _hud: LevelEditorHud = %Hud


func _ready() -> void:
	var skies: Array[Gradient] = []
	for sky: Array in SKIES:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray(sky)
		skies.append(gradient)
	_hud.biome_skies = skies
	_hud.get_level_name().level_name = "First tiles"
	_hud.get_layers().show_layers(PackedInt32Array([2, 1, 0]), 1, PackedInt32Array([0]))
	var icons: Array[Texture2D] = []
	for tool_name: String in TOOLS:
		icons.append(load(ICONS + tool_name + ".svg"))
	var tools: LevelEditorTools = _hud.get_tools()
	tools.icons = icons
	tools.hints = TOOL_HINTS
	tools.keys = TOOL_KEYS
	var options: UiChoice = CHOICE.instantiate()
	options.options = TOOL_OPTIONS
	options.is_joined = false
	options.is_vertical = true
	tools.get_options().add_child(options)
