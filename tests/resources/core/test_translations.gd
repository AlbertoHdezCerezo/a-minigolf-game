extends GdUnitTestSuite
## The texts the player reads are kept in one file per language, and scenes and code name
## them by key: the project loads every language file, every key has a text and is used,
## every key used has a text, and a part whose texts were moved holds keys, not words.

const FOLDER: String = "res://resources/core/translations/"
## The language the others are written from.
const SOURCE: String = "res://resources/core/translations/en.po"
const LOADED: String = "internationalization/locale/translations"
const LANGUAGE_FILE: String = "po"
## Where a key can be used.
const FOLDERS: Array[String] = ["res://scenes/", "res://lib/", "res://resources/"]
const KINDS: Array[String] = ["gd", "tscn", "tres", "json"]
## The first word of a key: the part of the game its text is read in.
const AREAS: Array[String] = ["editor", "hud", "sky", "tile", "ui"]
## The folders whose files hold no words any more. One is added as its texts are moved.
const MOVED: Array[String] = [
	"res://lib/ui/",
	"res://resources/core/skies/",
	"res://resources/core/tile_libraries/",
	"res://scenes/core/level_editor_hud/",
	"res://scenes/core/level_editor_tabs/",
	"res://scenes/core/level_game_hud/",
]
## A key: a part of the game, then words with dots between them.
const KEY: String = "(?:%s)(?:\\.[a-z0-9_]+)+"
## The part of a line that can hold texts, in each kind of file.
const TEXTS: Dictionary[String, String] = {
	# A property that is a text or a list of them. The name of a key of the keyboard is not
	# one: it is written as it is on the key.
	"tscn": '(?m)^(?!hint_key )[a-z0-9_/]+ = ((?:PackedStringArray\\()?".*)$',
	# All of it, but for comments, the inspector's groups and what is told to the programmer.
	"gd": '(?m)^(?!\\s*#)(?!@export_(?:sub)?group)(?!.*push_)(.*".*)$',
	"tres": '(?m)^(?:display_name|description) = (".*)$',
	"json": '"name": ("[^"]*")',
}
const QUOTED: String = '([&^]?"[^"]*")'
## What makes a text words, in each kind of file. A script also quotes names and paths, so
## there it is two words or more, or one with a capital that is not a StringName.
const WORDS: Dictionary[String, String] = {
	"tscn": '^"(.*\\p{L}.*)"$',
	"gd": '^(?:[&^]?"(.*\\p{L} \\p{L}.*)"|"(\\p{Lu}\\p{Ll}+)")$',
	"tres": '^"(.*\\p{L}.*)"$',
	"json": '^"(.*\\p{L}.*)"$',
}


func test_the_project_loads_every_language_file() -> void:
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == LANGUAGE_FILE:
			files.append(FOLDER + file)
	var loaded: PackedStringArray = ProjectSettings.get_setting(LOADED)

	assert_array(Array(loaded)).contains_exactly_in_any_order(files)


func test_every_key_starts_with_a_part_of_the_game_and_has_a_text() -> void:
	var source: Translation = load(SOURCE)
	var key := RegEx.create_from_string("^%s$" % _key())

	for name: StringName in source.get_message_list():
		(
			assert_bool(key.search(name) != null)
			. override_failure_message('"%s" is not a key like "hud.guide.aim"' % name)
			. is_true()
		)
		(
			assert_str(source.get_message(name))
			. override_failure_message('"%s" has no text' % name)
			. is_not_empty()
		)


func test_every_key_is_used() -> void:
	var used: Dictionary[String, bool] = _keys_used()

	for name: StringName in _keys():
		(
			assert_bool(used.has(name))
			. override_failure_message('"%s" is used by no script, scene or resource' % name)
			. is_true()
		)


func test_every_key_used_has_a_text() -> void:
	var keys: Array[String] = _keys()

	for name: String in _keys_used():
		(
			assert_bool(keys.has(name))
			. override_failure_message('"%s" is used, and %s has no such key' % [name, SOURCE])
			. is_true()
		)


func test_a_part_whose_texts_were_moved_holds_keys_not_words() -> void:
	var keys: Array[String] = _keys()

	for path: String in _files():
		if not MOVED.any(path.begins_with):
			continue
		for words: String in _words_in(path):
			(
				assert_bool(keys.has(words))
				. override_failure_message('%s holds the words "%s"' % [path, words])
				. is_true()
			)


## The keys of the language the others are written from.
func _keys() -> Array[String]:
	var source: Translation = load(SOURCE)
	var keys: Array[String] = []
	keys.assign(source.get_message_list())
	return keys


## The keys the scripts, scenes and resources of the game name.
func _keys_used() -> Dictionary[String, bool]:
	var quoted_key := RegEx.create_from_string('"(%s)"' % _key())
	var used: Dictionary[String, bool] = {}
	for path: String in _files():
		for found: RegExMatch in quoted_key.search_all(FileAccess.get_file_as_string(path)):
			used[found.get_string(1)] = true
	return used


## The texts of [param path] to check: words and, in files other than scripts, keys too.
func _words_in(path: String) -> Array[String]:
	var kind: String = path.get_extension()
	var texts := RegEx.create_from_string(TEXTS[kind])
	var quoted := RegEx.create_from_string(QUOTED)
	var worded := RegEx.create_from_string(WORDS[kind])
	var words: Array[String] = []
	for part: RegExMatch in texts.search_all(FileAccess.get_file_as_string(path)):
		for text: RegExMatch in quoted.search_all(part.get_string(1)):
			if worded.search(text.get_string()) != null:
				words.append(text.get_string().lstrip("&^").trim_prefix('"').trim_suffix('"'))
	return words


func _key() -> String:
	return KEY % "|".join(AREAS)


## Every script, scene and resource a key can be used in.
func _files() -> Array[String]:
	var files: Array[String] = []
	var folders: Array[String] = FOLDERS.duplicate()
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if KINDS.has(file.get_extension()):
				files.append(folder.path_join(file))
	return files
