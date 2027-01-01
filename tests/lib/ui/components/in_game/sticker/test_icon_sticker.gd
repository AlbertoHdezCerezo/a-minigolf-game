extends GdUnitTestSuite
## IconSticker on a PaperStage: it is round, in its tint, with its icon. FRONT-06, ARC-31.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STICKER: PackedScene = preload("res://lib/ui/components/in_game/sticker/icon_sticker.tscn")
const ICON: Texture2D = preload("res://assets/images/swipe_hand.svg")

var _sticker: IconSticker


func before_test() -> void:
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_sticker = STICKER.instantiate()
	_sticker.icon = ICON
	stage.add_child(_sticker)
	add_child(stage)


func test_it_is_round() -> void:
	assert_float(_sticker.size.x).is_equal(_sticker.size.y)
	assert_float(_sticker.corner_radius).is_equal(_sticker.size.x / 2.0)


func test_it_shows_its_icon_on_its_tint() -> void:
	var icon: TextureRect = _sticker.get_node(^"%Icon")
	var color: Panel = _sticker.get_node(^"%Color")

	assert_object(icon.texture).is_same(ICON)
	assert_that(color.self_modulate).is_equal(IconSticker.CONFIG.dark)
