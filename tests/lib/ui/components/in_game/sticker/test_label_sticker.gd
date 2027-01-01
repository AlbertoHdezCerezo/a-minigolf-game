extends GdUnitTestSuite
## LabelSticker on a PaperStage: it takes its shape and its relief from the look it is given, shows
## its word and the icons it has, and is drawn again when its word changes. FRONT-06, ARC-31.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STICKER: PackedScene = preload("res://lib/ui/components/in_game/sticker/label_sticker.tscn")
const ICON: Texture2D = preload("res://assets/images/swipe_hand.svg")
const CONFIG: StickerConfig = LabelSticker.CONFIG

var _sticker: LabelSticker


func before_test() -> void:
	_sticker = STICKER.instantiate()
	_sticker.word = "Play"


func test_it_is_shaped_as_its_look() -> void:
	_sticker.look = StickerConfig.LabelLook.MEDIUM
	_show()

	assert_vector(_sticker.size).is_equal(CONFIG.medium.size)
	assert_float(_sticker.corner_radius).is_equal(CONFIG.medium.corner_radius)
	assert_vector(Vector2(_sticker.printed.design_size)).is_equal(CONFIG.medium.size)


func test_its_own_peel_is_a_share_of_that_of_its_look() -> void:
	_sticker.look = StickerConfig.LabelLook.MEDIUM
	_sticker.height_share = 0.5
	_show()

	assert_float(_sticker.height_share).is_equal_approx(CONFIG.medium.peel_height * 0.5, 0.001)


func test_taken_off_the_stage_and_put_back_it_is_as_it_was() -> void:
	_sticker.look = StickerConfig.LabelLook.MEDIUM
	_show()
	var stage: Node = _sticker.get_parent()
	var height_before: float = _sticker.height_share

	stage.remove_child(_sticker)
	stage.add_child(_sticker)

	assert_float(_sticker.height_share).is_equal(height_before)
	assert_str((_printed(^"%Word") as Label).text).is_equal("Play")


func test_two_stickers_keep_their_own_corners_and_colour() -> void:
	var other: LabelSticker = STICKER.instantiate()
	other.look = StickerConfig.LabelLook.COMPACT
	other.tint = StickerConfig.Tint.GREEN
	_show()
	_sticker.get_parent().add_child(other)

	assert_int(_corners_of(_sticker)).is_equal(roundi(CONFIG.large.inner_radius))
	assert_int(_corners_of(other)).is_equal(roundi(CONFIG.compact.inner_radius))
	assert_that(_color_of(_sticker).self_modulate).is_equal(CONFIG.yellow)
	assert_that(_color_of(other).self_modulate).is_equal(CONFIG.green)


func test_it_shows_only_the_icons_it_has() -> void:
	_sticker.trailing_icon = ICON
	_show()

	assert_bool(_printed(^"%LeadingIcon").visible).is_false()
	assert_bool(_printed(^"%TrailingIcon").visible).is_true()
	assert_bool(_printed(^"%Word").visible).is_true()


func test_a_new_word_is_drawn() -> void:
	_show()
	_sticker.printed.render_target_update_mode = SubViewport.UPDATE_DISABLED

	_sticker.word = "Again"

	assert_str((_printed(^"%Word") as Label).text).is_equal("Again")
	assert_int(_sticker.printed.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func _show() -> void:
	var stage: PaperStage = auto_free(STAGE.instantiate())
	stage.add_child(_sticker)
	add_child(stage)


func _printed(path: NodePath) -> Control:
	return _sticker.get_node(path)


func _color_of(sticker: LabelSticker) -> Panel:
	return sticker.get_node(^"%Color")


func _corners_of(sticker: LabelSticker) -> int:
	return (_color_of(sticker).get_theme_stylebox(&"panel") as StyleBoxFlat).corner_radius_top_left
