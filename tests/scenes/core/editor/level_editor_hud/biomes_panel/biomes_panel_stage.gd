extends RefCounted
## A biomes panel for a test to press: over a small UI, with a library of one biome of the
## game, "moon", which the level has, and one saved, "dusk", in folders of its own, and
## one sky design, "rays". Test helper.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/biomes_panel/level_editor_biomes_panel.tscn"
)
const SHIPPED: String = "user://test_level_editor_biomes_panel/shipped"
const SAVED: String = "user://test_level_editor_biomes_panel/saved"
const DESIGNS: String = "user://test_level_editor_biomes_panel/skies"
const FLAG: StringName = &"palette/flag_color"
## The flag of each biome the library starts with.
const MOON_FLAG: Color = Color("#102030")
const DUSK_FLAG: Color = Color("#405060")

var panel: LevelEditorBiomesPanel
var status: LevelEditorBiomesPanelStatus
var library: BiomeLibrary
## The ids the panel asked the level to use, and the biomes it said the level has.
var used: Array[StringName] = []
var level_biomes: Array[BiomeConfig] = []

var _suite: GdUnitTestSuite
var _screen: FakeTouchScreen


## Puts the stage in [param suite], which frees it.
func _init(suite: GdUnitTestSuite) -> void:
	_suite = suite
	var moon: BiomeConfig = new_biome("Moon")
	moon.palette.flag_color = MOON_FLAG
	BiomeLibrary.new(PackedStringArray([SHIPPED])).save(&"moon", moon)
	library = BiomeLibrary.new(PackedStringArray([SHIPPED, SAVED]))
	var dusk: BiomeConfig = new_biome("Dusk")
	dusk.palette.flag_color = DUSK_FLAG
	library.save(&"dusk", dusk)
	var designs := SkyShapeLibrary.new(PackedStringArray([DESIGNS]))
	var rays := RaysSkyShapeConfig.new()
	rays.resource_name = "Rays"
	rays.spread = 0.8
	designs.save(&"rays", rays)
	var root: UiRoot = suite.auto_free(UiRootFixture.make())
	suite.add_child(root)
	status = LevelEditorBiomesPanelStatus.new()
	status.is_open = true
	panel = SCENE.instantiate()
	panel.status = status
	panel.library = library
	panel.sky_designs = designs
	panel.used_id = &"moon"
	panel.biome_used.connect(func(id: StringName) -> void: used.append(id))
	panel.level_biome_changed.connect(func(biome: BiomeConfig) -> void: level_biomes.append(biome))
	root.add_child(panel)
	panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(suite.get_viewport())


## Returns a biome called [param name] with every part, as a biome starts.
static func new_biome(name: String) -> BiomeConfig:
	var made: BiomeConfig = BiomeConfig.new().copy()
	made.resource_name = name
	return made


## Deletes the files the stage made.
func clean_up() -> void:
	for folder: String in [SHIPPED, SAVED, DESIGNS]:
		if DirAccess.dir_exists_absolute(folder):
			for file: String in DirAccess.get_files_at(folder):
				DirAccess.remove_absolute(folder.path_join(file))
			DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


## Waits for the containers to give the controls their places.
func settle() -> void:
	await _suite.get_tree().process_frame
	await _suite.get_tree().process_frame


## Picks the biome called [param id], and waits for it to show.
func pick(id: StringName) -> void:
	status.picked_id = id
	await settle()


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


## Returns the ids of the biomes listed, in order.
func ids() -> Array[StringName]:
	var listed: Array[StringName] = []
	for item: UiBrowserItem in panel.get_browser().items:
		listed.append(item.id)
	return listed


## Returns the item of the biome called [param id].
func item(id: StringName) -> LevelEditorBiomeBrowserItem:
	return panel.get_browser().items[ids().find(id)]


## Returns the changes not saved of the biome called [param id].
func draft(id: StringName) -> BiomeConfig:
	return status.drafts[id]
