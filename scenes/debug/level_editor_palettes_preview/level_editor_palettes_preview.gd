extends Control
## The palettes panel of the level editor over the sky of a biome, to look at and to press,
## until the editor's HUD holds it. It keeps the biome the panel takes new palettes from,
## and applies the palette the panel says; the sky behind shows the biome's. Palettes are
## saved where the game saves them. Debug only.

## What the panel shows: the scene holds it, as the editor's HUD will.
var _status: LevelEditorPalettesPanelStatus = LevelEditorPalettesPanelStatus.new()
var _biome: BiomeConfig

@onready var _sky: TextureRect = %Sky
@onready var _ui: UiRoot = %Ui
@onready var _panel: LevelEditorPalettesPanel = %Panel


func _ready() -> void:
	# There is no settings screen here: the UI is drawn with the settings' defaults.
	_ui.settings = UiSettings.new()
	_biome = BiomeLibrary.new().read(BiomeLibrary.DEFAULT).value
	_biome.sky.changed.connect(_show_sky)
	_status.is_open = true
	_panel.status = _status
	_panel.biome = _biome
	_panel.palette_applied.connect(_on_panel_palette_applied)
	_show_sky()


func _show_sky() -> void:
	var texture: GradientTexture2D = _sky.texture
	texture.gradient.colors = PackedColorArray(
		[_biome.sky.top_color, _biome.sky.center_color, _biome.sky.bottom_color]
	)


func _on_panel_palette_applied(palette: ColourPalette) -> void:
	palette.apply_to(_biome)
