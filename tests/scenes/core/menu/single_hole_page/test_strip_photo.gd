extends GdUnitTestSuite
## StripPhoto: its sticker says how hard its level is, also while the level is locked. LVL-09,
## FRONT-04, MODE-04.

const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const PHOTO: PackedScene = preload("res://scenes/core/menu/single_hole_page/strip_photo.tscn")
const PRINTS: PackedScene = preload(
	"res://scenes/core/menu/single_hole_page/difficulty_sticker_prints.tscn"
)
const FLAG: PackedScene = preload("res://scenes/core/menu/single_hole_page/new_flag_print.tscn")
const DRAWING: String = "res://assets/images/difficulty_stickers/difficulty_sticker_%d.svg"

var _photo: StripPhoto


func before_test() -> void:
	var stickers: Node = auto_free(PRINTS.instantiate())
	add_child(stickers)
	var prints: Array[PaperPrint] = []
	prints.assign(stickers.get_children())
	_photo = auto_free(PHOTO.instantiate())
	add_child(_photo)
	_photo.print_difficulty_stickers(prints)


func test_its_sticker_is_the_one_of_how_hard_its_level_is(
	difficulty: int, _test_parameters := [[1], [2], [3], [4], [5]]
) -> void:
	_photo.show_level(_listing(difficulty, false), Color.BLACK)

	assert_str(_drawing_shown()).is_equal(DRAWING % difficulty)


func test_a_locked_level_shows_its_sticker_too() -> void:
	_photo.show_level(_listing(4, true), Color.BLACK)

	assert_str(_drawing_shown()).is_equal(DRAWING % 4)
	assert_bool((_photo.get_node(^"%DifficultySticker") as PaperSheet).visible).is_true()


func test_another_level_brings_its_own_sticker() -> void:
	_photo.show_level(_listing(1, false), Color.BLACK)

	_photo.show_level(_listing(5, false), Color.BLACK)

	assert_str(_drawing_shown()).is_equal(DRAWING % 5)


func test_a_sticker_its_side_and_its_shadow_have_one_shape(
	sticker: String, _test_parameters := [["DifficultySticker"], ["Flag"]]
) -> void:
	var flag: PaperPrint = auto_free(FLAG.instantiate())
	add_child(flag)
	_photo.print_flag(flag)
	_photo.show_level(_listing(2, false), Color.BLACK)

	var face: PaperSheet = _photo.get_node("%" + sticker)
	for part: String in ["Edge", "Shadow"]:
		var under: PaperSheet = _photo.get_node("%" + sticker + part)
		assert_object(under.printed).is_same(face.printed)
		assert_vector(under.get_shown_curl()).is_equal(face.get_shown_curl())
		assert_bool(under.visible).is_equal(face.visible)


func test_a_level_that_is_not_new_has_no_flag_and_no_shadow_of_one() -> void:
	_photo.show_level(_listing(2, true), Color.BLACK)

	for part: String in ["Flag", "FlagEdge", "FlagShadow"]:
		assert_bool((_photo.get_node("%" + part) as PaperSheet).visible).is_false()


func test_there_is_a_sticker_for_each_difficulty_a_level_can_have() -> void:
	var stickers: Node = auto_free(PRINTS.instantiate())

	assert_int(stickers.get_child_count()).is_equal(LevelFormat.MAX_DIFFICULTY)


func _listing(difficulty: int, is_locked: bool) -> LevelListing:
	var level: Level = MadeLevels.level(&"made", "Made", is_locked)
	level.difficulty = difficulty
	return LevelListing.new(level)


## Returns the path of what is drawn on its sticker.
func _drawing_shown() -> String:
	var sticker: PaperSheet = _photo.get_node(^"%DifficultySticker")
	var drawing: TextureRect = sticker.printed.get_child(0)
	return drawing.texture.resource_path
