extends GdUnitTestSuite
## Everything the game keeps as texts in files follows one convention: the data class names its
## store as a static [code]store[/code], a TextStore of its own; what the store saves it loads back
## the same; and a text that is not its kind of data is refused with a reason. A library of
## such files leaves to FileLibrary what every library does.

const FOLDERS: Array[String] = ["res://scenes/", "res://lib/", "res://utils/"]
const STORE: StringName = &"store"
const SAVED: String = "user://test_stored_data/saved.txt"
## What FileLibrary does for every library.
const SHARED: Array[String] = [
	"save",
	"delete",
	"set_aside",
	"is_saved",
	"saved_at",
	"path_of",
	"free_id",
	"copy_of",
	"duplicate"
]


func after_test() -> void:
	DirAccess.remove_absolute(SAVED)
	DirAccess.remove_absolute(SAVED.get_base_dir())


func test_the_game_keeps_its_kinds_of_data_in_files() -> void:
	var kinds: Array[String] = []
	for kind: GDScript in _stored_kinds():
		kinds.append(kind.get_global_name())
	kinds.sort()

	(
		assert_array(kinds)
		. is_equal(
			[
				"BiomeConfig",
				"ColourPalette",
				"Course",
				"CourseProgress",
				"HoleData",
				"Level",
				"LevelEditorLayerHints",
				"LevelRecord",
				"PlayerSettings",
				"SkyShapeConfig",
				"Soundscape",
			]
		)
	)


func test_every_store_is_the_store_of_one_data_class() -> void:
	var used: Array[String] = []
	for kind: GDScript in _stored_kinds():
		var store: TextStore = kind.get(STORE)
		var script: GDScript = store.get_script()
		used.append(script.get_global_name())

	var store_classes: Array[String] = _store_classes()
	assert_array(store_classes).is_not_empty()
	for store_class: String in store_classes:
		(
			assert_int(used.count(store_class))
			. override_failure_message("%s is the store of no data class, or of many" % store_class)
			. is_equal(1)
		)


func test_what_a_store_saves_it_loads_back_the_same() -> void:
	for kind: GDScript in _stored_kinds():
		var store: TextStore = kind.get(STORE)
		var text: String = store.format.to_text(_new_of(kind))

		assert_int(store.save_to(_new_of(kind), SAVED)).is_equal(OK)

		var parsed: Parsed = store.load_from(SAVED)
		assert_str(parsed.error).is_empty()
		assert_bool(is_instance_of(parsed.value, kind)).is_true()
		assert_str(store.format.to_text(parsed.value)).is_equal(text)


func test_a_text_that_is_not_its_kind_of_data_is_refused_with_a_reason() -> void:
	for kind: GDScript in _stored_kinds():
		var store: TextStore = kind.get(STORE)

		for text: String in ["", "not this", "{}"]:
			var parsed: Parsed = store.read(text)
			assert_that(parsed.value).is_null()
			assert_str(parsed.error).is_not_empty()


func test_a_copy_of_what_can_be_copied_is_saved_the_same() -> void:
	var copied: Array[String] = []
	for kind: GDScript in _stored_kinds():
		var original: Object = _new_of(kind)
		if not original.has_method(&"copy"):
			continue
		copied.append(kind.get_global_name())
		var store: TextStore = kind.get(STORE)
		var copies: Array[Object] = []

		await (
			assert_error(func() -> void: copies.append(Duplicator.duplicate_of(original)))
			. is_success()
		)

		# A biome's copy has the parts it leaves empty, so it is a copy of that one that is the same.
		var again: Object = Duplicator.duplicate_of(copies[0])
		assert_str(store.format.to_text(again)).is_equal(store.format.to_text(copies[0]))
	assert_array(copied).contains(["BiomeConfig", "ColourPalette", "HoleData"])


func test_no_library_writes_again_what_the_shared_one_does() -> void:
	var checked: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var name: String = entry["class"]
		var path: String = entry["path"]
		if not name.ends_with("Library") or name == "FileLibrary" or not _is_ours(path):
			continue
		checked.append(name)
		var text: String = FileAccess.get_file_as_string(path)
		for method: String in SHARED:
			(
				assert_bool(text.contains("\nfunc %s(" % method))
				. override_failure_message("%s has a %s of its own" % [name, method])
				. is_false()
			)
	assert_array(checked).contains(["HoleLibrary", "ColourPaletteLibrary"])


func _is_ours(path: String) -> bool:
	return FOLDERS.any(path.begins_with)


## The classes of the game that name a store.
func _stored_kinds() -> Array[GDScript]:
	var kinds: Array[GDScript] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path: String = entry["path"]
		if not _is_ours(path):
			continue
		# Only a script that says "store" is loaded: loading every script would be slow.
		if not FileAccess.get_file_as_string(path).contains("static var %s" % STORE):
			continue
		var script: GDScript = load(path)
		if script.get(STORE) is TextStore:
			kinds.append(script)
	return kinds


## A new one of [param kind]. A kind that is abstract is made as the first of the classes
## that extend it, by name. A level is not saved without the hole it plays.
func _new_of(kind: GDScript) -> Object:
	if kind == Level:
		var level := Level.new()
		level.hole = &"tower_stair"
		return level
	if not kind.is_abstract():
		return kind.new()
	var subclasses: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry["base"] == kind.get_global_name():
			subclasses.append(entry["path"])
	subclasses.sort()
	var subclass: GDScript = load(subclasses[0])
	return subclass.new()


## The names of the classes that extend TextStore.
func _store_classes() -> Array[String]:
	var bases: Dictionary[String, String] = {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		bases[entry["class"]] = entry["base"]
	var stores: Array[String] = []
	for name: String in bases:
		var base: String = bases[name]
		while bases.has(base) and base != "TextStore":
			base = bases[base]
		if base == "TextStore":
			stores.append(name)
	return stores
