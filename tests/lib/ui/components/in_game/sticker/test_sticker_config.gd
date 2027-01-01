extends GdUnitTestSuite
## StickerConfig: a screen that picks a look or a colour gets the one of that name.
## FRONT-06, ART-01.

const CONFIG: StickerConfig = preload("res://lib/ui/components/in_game/sticker/sticker.tres")


func test_each_look_of_a_label_sticker_is_the_one_of_its_name() -> void:
	var sizes: Array[Vector2] = []
	for look: StickerConfig.LabelLook in StickerConfig.LabelLook.values():
		sizes.append(CONFIG.get_label_look(look).size)

	assert_array(sizes).is_equal(
		[CONFIG.large.size, CONFIG.medium.size, CONFIG.small.size, CONFIG.compact.size]
	)


func test_each_tint_is_the_colour_of_its_name() -> void:
	var colors: Array[Color] = []
	for tint: StickerConfig.Tint in StickerConfig.Tint.values():
		colors.append(CONFIG.get_color(tint))

	assert_array(colors).is_equal(
		[CONFIG.yellow, CONFIG.green, CONFIG.pink, CONFIG.white, CONFIG.dark, CONFIG.blue]
	)
