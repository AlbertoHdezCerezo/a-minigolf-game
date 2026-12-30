extends GdUnitTestSuite
## What the palettes panel shows of the picked palette: every colour a biome has is called
## by a name of its own. EDIT-13.


func test_every_colour_a_biome_has_is_named() -> void:
	assert_array(LevelEditorPaletteDetails.COLOUR_NAMES.keys()).contains_exactly_in_any_order(
		ColourPalette.keys()
	)
