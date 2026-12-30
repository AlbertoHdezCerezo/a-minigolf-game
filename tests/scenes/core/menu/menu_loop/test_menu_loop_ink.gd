extends GdUnitTestSuite
## MenuLoop: the title and the hint are written in the ink that reads over the sky of every biome
## of the game, and the hint stays pale. FRONT-01, ART-01, PLAT-11.

const MENU: PackedScene = preload("res://scenes/core/menu/menu_loop/menu_loop.tscn")
## What large words need to be read, by the accessibility guidelines, and what the light of the room
## adds to a colour.
const READABLE: float = 3.0
const ROOM_LIGHT: float = 0.05

var _menu: MenuLoop


func before_test() -> void:
	_menu = auto_free(MENU.instantiate())
	add_child(_menu)


func test_the_title_reads_over_the_sky_of_every_biome() -> void:
	var title: LandingTitle = _menu.get_node(^"%LandingTitle")
	var library := BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))
	assert_array(library.ids()).is_not_empty()
	for id: StringName in library.ids():
		var biome: BiomeConfig = library.read(id).value

		_menu.read_over(biome.sky)

		for behind: Color in [biome.sky.top_color, biome.sky.center_color]:
			(
				assert_float(_contrast(behind, title.ink))
				. override_failure_message("The title does not read over %s." % id)
				. is_greater(READABLE)
			)


func test_the_hint_is_in_the_ink_of_the_title_and_stays_pale() -> void:
	var hint: SwipeHint = _menu.get_node(^"%SwipeHint")
	var title: LandingTitle = _menu.get_node(^"%LandingTitle")
	var solid: float = hint.modulate.a
	var sky := SkyConfig.new()
	sky.center_color = Color.WHITE

	_menu.read_over(sky)

	assert_that(hint.modulate).is_equal(Color(title.ink, solid))
	assert_float(solid).is_less(1.0)


## Returns how much two colours stand out from each other: 1 not at all, 21 black from white.
func _contrast(one: Color, other: Color) -> float:
	var first: float = one.srgb_to_linear().get_luminance() + ROOM_LIGHT
	var second: float = other.srgb_to_linear().get_luminance() + ROOM_LIGHT
	return maxf(first, second) / minf(first, second)
