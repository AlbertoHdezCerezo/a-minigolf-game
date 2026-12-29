extends GdUnitTestSuite
## The soundscape preview: one picked plays, and each slider turns its own bus down. ARC-36.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const PREVIEW: PackedScene = preload(
	"res://scenes/debug/soundscape_preview/soundscape_preview.tscn"
)

var _preview: Control
var _screen: FakeTouchScreen


func before_test() -> void:
	_preview = auto_free(PREVIEW.instantiate())
	add_child(_preview)
	_screen = FakeTouchScreen.new(get_viewport())
	await get_tree().process_frame
	await get_tree().process_frame


func test_a_tap_on_a_soundscape_plays_it_and_on_silence_stops_it() -> void:
	var choice: UiChoice = _preview.get_node("%Choice")
	var player: SoundscapePlayer = _preview.get_node("%SoundscapePlayer")
	player.fade_seconds = 0.0

	_screen.tap(0, choice.get_button(1).get_global_rect().get_center())
	assert_int(player.get_child_count()).is_equal(1)

	_screen.tap(0, choice.get_button(0).get_global_rect().get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(player.get_child_count()).is_equal(0)


func test_a_slider_turns_down_its_bus_and_no_other() -> void:
	var slider: UiSlider = _preview.get_node("%Nature")

	slider.value_changed.emit(0.25)

	var nature: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Nature"))
	var music: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Music"))
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Nature"), 1.0)
	assert_float(nature).is_equal_approx(0.25, 0.0001)
	assert_float(music).is_equal_approx(1.0, 0.0001)


func test_a_file_that_changes_is_heard_and_one_with_a_mistake_is_not() -> void:
	var folder: String = create_temp_dir("soundscapes")
	_write(folder, '{"version": 1, "name": "Before"}')
	var preview: Control = auto_free(PREVIEW.instantiate())
	preview.set("directory", folder)
	add_child(preview)
	var choice: UiChoice = preview.get_node("%Choice")
	var player: SoundscapePlayer = preview.get_node("%SoundscapePlayer")
	var status: Label = preview.get_node("%Status")
	var file_check: Timer = preview.get_node("%FileCheck")
	choice.picked.emit(1)
	assert_str(status.text).contains("Before")

	_write(folder, '{"version": 1, "name": "After"}')
	file_check.timeout.emit()
	assert_str(status.text).contains("After")
	var playing: int = player.get_child_count()

	_write(folder, '{"version": 1, "volume": 7}')
	file_check.timeout.emit()
	assert_str(status.text).contains("volume")
	assert_int(player.get_child_count()).is_equal(playing)


func _write(folder: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(folder.path_join("place.json"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
