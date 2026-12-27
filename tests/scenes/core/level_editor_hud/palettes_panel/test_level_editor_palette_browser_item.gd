extends GdUnitTestSuite
## LevelEditorPaletteBrowserItem: a palette as the palettes panel lists it, called by its
## name, noted and tagged by whose it is, with a picture it is given and keeps. EDIT-13, ARC-21.


func _palette(name: String) -> ColourPalette:
	var palette := ColourPalette.new()
	palette.resource_name = name
	palette.colours = {
		&"sky/top_color": Color.RED,
		&"sky/center_color": Color.RED,
		&"sky/bottom_color": Color.RED,
		&"palette/flag_color": Color.BLUE,
	}
	return palette


func test_it_is_called_by_its_id_and_the_name_of_its_palette() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette("Dusk"), true, false, false)

	assert_str(item.id).is_equal("dusk")
	assert_str(item.title).is_equal("Dusk")


func test_a_palette_with_no_name_is_called_so() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette(""), true, false, false)

	assert_str(item.title).is_equal(LevelEditorPaletteBrowserItem.NO_NAME)


@warning_ignore("unused_parameter")
func test_it_is_noted_and_tagged_by_whose_it_is_and_the_state_it_is_in(
	is_saved: bool,
	has_draft: bool,
	is_in_use: bool,
	tag: String,
	note: String,
	_test_parameters := [
		[true, false, false, "saved", "Yours"],
		[false, false, false, "game", "Comes with the game"],
		[true, false, true, "saved", "Yours · In use"],
		[false, false, true, "game", "Comes with the game · In use"],
		[true, true, false, "saved", "Yours · Not saved"],
		[false, true, true, "saved", "Yours · Not saved"],
	]
) -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette("Dusk"), is_saved, has_draft, is_in_use)

	assert_array(item.tags).is_equal([StringName(tag)])
	assert_str(item.note).is_equal(note)


func test_every_tag_has_a_filter() -> void:
	assert_array(LevelEditorPaletteBrowserItem.FILTER_NAMES.keys()).is_equal(
		[LevelEditorPaletteBrowserItem.TAG_SAVED, LevelEditorPaletteBrowserItem.TAG_GAME]
	)


func test_it_needs_a_picture_until_it_is_given_one() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")
	item.show_palette(_palette("Dusk"), true, false, false)
	assert_bool(item.needs_picture()).is_true()

	item.show_picture(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))

	assert_bool(item.needs_picture()).is_false()


func test_it_needs_a_picture_again_once_a_colour_changes_and_not_for_a_name() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")
	item.show_palette(_palette("Dusk"), true, false, false)
	item.show_picture(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))

	item.show_palette(_palette("Dawn"), true, true, false)
	assert_bool(item.needs_picture()).is_false()

	var changed: ColourPalette = _palette("Dawn")
	changed.colours[&"palette/flag_color"] = Color.GREEN
	item.show_palette(changed, true, true, false)
	assert_bool(item.needs_picture()).is_true()


func test_a_new_picture_is_shown_in_the_one_it_has() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")
	item.show_palette(_palette("Dusk"), true, false, false)
	var picture: Texture2D = item.picture
	var image: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.GREEN)

	item.show_picture(image)

	assert_object(item.picture).is_same(picture)
	assert_int(item.picture.get_width()).is_equal(4)


func test_given_no_picture_it_keeps_the_one_it_has_and_asks_for_none() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")
	item.show_palette(_palette("Dusk"), true, false, false)
	item.show_picture(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))

	item.show_picture(null)

	assert_int(item.picture.get_width()).is_equal(4)
	assert_bool(item.needs_picture()).is_false()
