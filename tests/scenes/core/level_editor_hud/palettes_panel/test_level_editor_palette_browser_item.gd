extends GdUnitTestSuite
## LevelEditorPaletteBrowserItem: a palette as the palettes panel lists it, called by its
## name, noted by its state, with a picture it is given and keeps. EDIT-13, ARC-21.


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

	assert_str(item.title).is_equal("No name")


func test_it_is_noted_by_the_state_it_is_in() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette("Dusk"), true, false, false)
	assert_str(item.note).is_empty()
	assert_bool(item.is_changed).is_false()

	item.show_palette(_palette("Dusk"), true, false, true)
	assert_str(item.note).is_equal(LevelEditorPaletteBrowserItem.NOTE_IN_USE)

	item.show_palette(_palette("Dusk"), true, true, true)
	assert_str(item.note).is_equal(LevelEditorPaletteBrowserItem.NOTE_NOT_SAVED)
	assert_bool(item.is_changed).is_true()


func test_its_state_says_how_many_colours_are_changed() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette("Dusk"), true, false, true)
	assert_str(item.state).is_equal(LevelEditorPaletteBrowserItem.NOTE_IN_USE)
	assert_bool(item.is_state_positive).is_true()

	item.show_palette(_palette("Dusk"), true, true, true, 2)
	assert_str(item.state).is_equal("Not saved · 2 colours changed")
	assert_bool(item.is_state_positive).is_false()

	item.show_palette(_palette("Dusk"), true, true, false, 1)
	assert_str(item.state).is_equal("Not saved · 1 colour changed")


func test_it_can_be_copied_and_deleted_only_if_it_is_told_so() -> void:
	var item := LevelEditorPaletteBrowserItem.new(&"dusk")

	item.show_palette(_palette("Dusk"), false, false, false)

	assert_bool(item.can_be_copied).is_true()
	assert_bool(item.can_be_deleted).is_false()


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
