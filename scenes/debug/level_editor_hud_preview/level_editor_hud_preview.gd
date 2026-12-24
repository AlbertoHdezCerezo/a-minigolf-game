extends Control
## The level editor's HUD over a sky, filled with what a level would give it, to look at
## and to press: nothing listens to what it asks. Debug only.

const CHOICE: PackedScene = preload("res://lib/ui/components/ui_choice.tscn")
const ICONS: String = "res://scenes/core/level_editor_hud/icons/"
const TOOLS: PackedStringArray = ["tool_tile", "tool_area", "tool_ramp", "tool_move"]
const TOOL_HINTS: PackedStringArray = ["Tiles", "Areas", "Ramps", "Move"]
const TOOL_KEYS: PackedStringArray = ["1", "2", "3", "4"]
const TOOL_OPTIONS: PackedStringArray = ["Draw", "Erase", "Walls"]

@onready var _hud: LevelEditorHud = %Hud


func _ready() -> void:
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
