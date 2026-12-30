extends RefCounted
## A palettes panel for a test to press: over a small UI, with a library of one palette of
## the game, "moon", and one saved, "dusk", in folders of its own, and the biome of a
## level. Test helper.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/palettes_panel/level_editor_palettes_panel.tscn"
)
const BIOMES: String = "user://test_level_editor_palettes_panel/biomes"
const SAVED: String = "user://test_level_editor_palettes_panel/saved"
const FLAG: StringName = &"palette/flag_color"
## The flag of each palette the library starts with.
const MOON_FLAG: Color = Color("#102030")
const DUSK_FLAG: Color = Color("#405060")

var panel: LevelEditorPalettesPanel
var status: LevelEditorDraftsStatus
var library: ColourPaletteLibrary
var biome: BiomeConfig
## The palettes the panel said to apply.
var applied: Array[ColourPalette] = []

var _suite: GdUnitTestSuite
var _screen: FakeTouchScreen


## Puts the stage in [param suite], which frees it.
func _init(suite: GdUnitTestSuite) -> void:
	_suite = suite
	DirAccess.make_dir_recursive_absolute(BIOMES)
	var biomes := BiomeLibrary.new(PackedStringArray([BIOMES]))
	var moon: BiomeConfig = new_biome("Moon")
	moon.palette.flag_color = MOON_FLAG
	biomes.save(&"moon", moon)
	library = ColourPaletteLibrary.new(SAVED, biomes)
	var dusk: ColourPalette = ColourPalette.of(new_biome("Dusk"))
	dusk.colours[FLAG] = DUSK_FLAG
	library.save(&"dusk", dusk)
	biome = new_biome("Level")
	var root: UiRoot = suite.auto_free(UiRootFixture.make())
	suite.add_child(root)
	status = LevelEditorDraftsStatus.new()
	status.is_open = true
	panel = SCENE.instantiate()
	panel.status = status
	panel.biome = biome
	panel.library = library
	root.add_child(panel)
	panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(suite.get_viewport())
	panel.palette_applied.connect(func(palette: ColourPalette) -> void: applied.append(palette))


## Returns a biome called [param name] with every part, as a biome starts.
static func new_biome(name: String) -> BiomeConfig:
	var made := BiomeConfig.new()
	made.resource_name = name
	for section: StringName in BiomeFormat.SECTIONS:
		made.set(section, BiomeFormat.new_part(section))
	return made


## Deletes the files the stage made.
func clean_up() -> void:
	for folder: String in [BIOMES, SAVED]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(BIOMES.get_base_dir())


## Waits for the containers to give the controls their places.
func settle() -> void:
	await _suite.get_tree().process_frame
	await _suite.get_tree().process_frame


## Taps the middle of [param control].
func tap(control: Control) -> void:
	_screen.tap(0, control.get_global_rect().get_center())


## Presses the part of the details called [param part_name], which must show.
func press(part_name: String) -> void:
	var part: Control = panel.get_details().get_node("%" + part_name)
	_suite.assert_bool(part.is_visible_in_tree()).is_true()
	tap(part)
	await settle()


## Whether the part of the details called [param part_name] shows.
func shows(part_name: String) -> bool:
	var part: Control = panel.get_details().get_node("%" + part_name)
	return part.is_visible_in_tree()


## Returns the ids of the palettes listed, in order.
func ids() -> Array[StringName]:
	var listed: Array[StringName] = []
	for item: UiBrowserItem in panel.get_browser().items:
		listed.append(item.id)
	return listed


## Returns the item of the palette called [param id].
func item(id: StringName) -> LevelEditorPaletteBrowserItem:
	return panel.get_browser().items[ids().find(id)]


## Returns the changes not saved of the palette called [param id].
func draft(id: StringName) -> ColourPalette:
	return status.drafts[id]
