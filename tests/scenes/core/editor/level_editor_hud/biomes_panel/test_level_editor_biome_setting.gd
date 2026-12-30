extends GdUnitTestSuite
## LevelEditorBiomeSetting: it shows a number of a config between the ends the config
## gives it, in its unit, and says where the person moves it. EDIT-13, ARC-21.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/biomes_panel/level_editor_biome_setting.tscn"
)

var _row: LevelEditorBiomeSetting


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_row = SCENE.instantiate()
	root.add_child(_row)


func test_it_shows_the_value_between_the_ends_of_its_setting() -> void:
	var shape := BandsSkyShapeConfig.new()
	shape.tilt_degrees = 30.0

	_row.show_setting(shape, &"tilt_degrees")

	assert_float(_row.get_slider().min_value).is_equal(-90.0)
	assert_float(_row.get_slider().max_value).is_equal(90.0)
	assert_float(_row.get_slider().value).is_equal(30.0)


func test_the_value_is_written_with_its_unit() -> void:
	var shape := BandsSkyShapeConfig.new()
	shape.tilt_degrees = 30.0

	_row.show_setting(shape, &"tilt_degrees")

	assert_str(_row.get_value_text()).is_equal("30.00°")


func test_a_counted_value_is_written_whole() -> void:
	var shape := BandsSkyShapeConfig.new()
	shape.repeats = 4.0

	_row.show_setting(shape, &"repeats")

	assert_str(_row.get_value_text()).is_equal("4")


func test_a_move_of_its_slider_is_said_and_changes_no_config() -> void:
	var fog := FogConfig.new()
	_row.show_setting(fog, &"strength")
	var said: Array[float] = []
	_row.value_changed.connect(func(value: float) -> void: said.append(value))

	_row.get_slider().value_changed.emit(0.25)

	assert_array(said).is_equal([0.25])
	assert_float(fog.strength).is_equal(1.0)
