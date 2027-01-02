class_name FileLibrary
extends RefCounted
## One kind of data kept as files in a few folders: the ones that ship with the game and the
## ones saved on this device. Each is known by its id, a [StorageId]: the name of its file
## without the extension. Two with the same id: the one in the later folder takes the
## other's place. The last folder is where it saves, and the only one it deletes from. A saved
## file it read and could not make sense of is never written over: it is set aside first. A kind
## of data extends this to name its store and its folders, and writes none of this again.

## What the name of a file set aside ends with, and a number from the second one on.
const SET_ASIDE: String = ".broken"
## The id of something whose name has nothing an id can keep.
const PLAIN_ID: String = "item"

var _store: FileStore
var _directories: PackedStringArray
## The ids of the saved files that could not be read, to set aside before they are written over.
var _refused: Dictionary[StringName, bool] = {}


func _init(store: FileStore, directories: PackedStringArray) -> void:
	_store = store
	_directories = directories


## The ids of everything kept, in alphabetical order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for directory: String in _directories:
		for file: String in _store.files_in(directory):
			var id: String = file.get_basename()
			if StorageId.is_valid(id) and not found.has(StringName(id)):
				found.append(StringName(id))
	_sort(found)
	return found


## Whether there is one known as [param id].
func has(id: StringName) -> bool:
	return not path_of(id).is_empty()


## The file of [param id], or an empty path when there is none.
func path_of(id: StringName) -> String:
	if not StorageId.is_valid(id):
		return ""
	for index: int in range(_directories.size() - 1, -1, -1):
		var path: String = _path_in(_directories[index], id)
		if _store.has_file(path):
			return path
	return ""


## Whether [param id] is saved on this device.
func is_saved(id: StringName) -> bool:
	if not StorageId.is_valid(id) or _directories.is_empty():
		return false
	return _store.has_file(_path_in(_saved_directory(), id))


## Whether [param id] is in a folder it never deletes from, so it is there without what is
## saved on this device.
func is_shipped(id: StringName) -> bool:
	if not StorageId.is_valid(id):
		return false
	for directory: String in _directories.slice(0, -1):
		if _store.has_file(_path_in(directory, id)):
			return true
	return false


## When [param id] was last saved on this device, in seconds since 1970, or 0 when it is not
## saved here.
func saved_at(id: StringName) -> int:
	return FileAccess.get_modified_time(_path_in(_saved_directory(), id)) if is_saved(id) else 0


## Reads [param id].
func read(id: StringName) -> Parsed:
	var parsed: Parsed = _store.load_from(path_of(id))
	if parsed.value == null and is_saved(id):
		_refused[id] = true
	else:
		_refused.erase(id)
	return parsed


## Saves [param value] as [param id] on this device. A file there that [method read] could not read
## is set aside first; while it cannot be, nothing is saved.
func save(id: StringName, value: Variant) -> Error:
	if not StorageId.is_valid(id) or _directories.is_empty():
		return ERR_INVALID_PARAMETER
	var error: Error = OK
	if _refused.has(id) and is_saved(id):
		error = set_aside(id)
	if error == OK:
		error = _store.save_to(value, _path_in(_saved_directory(), id))
	if error == OK:
		_refused.erase(id)
	return error


## Deletes what is saved as [param id]. What ships with the game stays: ERR_DOES_NOT_EXIST.
func delete(id: StringName) -> Error:
	if not is_saved(id):
		return ERR_DOES_NOT_EXIST
	var error: Error = _store.delete_file(_path_in(_saved_directory(), id))
	if error == OK:
		_refused.erase(id)
	return error


## Saves a copy of [param id] under an id of its own, called as [method copy_of] says. The copy
## is of what is kept; one that cannot be read is not copied: ERR_FILE_CANT_READ.
func duplicate(id: StringName, words: String, untitled: String) -> Error:
	var parsed: Parsed = read(id)
	if parsed.value == null:
		return ERR_FILE_CANT_READ
	var original: Object = parsed.value
	var copy: Object = copy_of(original, words, untitled)
	return save(free_id(_name_of(copy)), copy)


## Returns a copy of [param value] to work on, not saved, called after it: [param words] with
## its name in the {name} gap. A long name is cut, and not the words around it. The copy of one
## with no name is called [param untitled].
func copy_of(value: Object, words: String, untitled: String) -> Object:
	var name: String = _name_of(value).strip_edges()
	var copy_name: String = untitled
	if not name.is_empty():
		var room: int = TextFormat.MAX_NAME_LENGTH - words.format({name = ""}).length()
		copy_name = words.format({name = name.left(room).strip_edges()})
	return Duplicator.duplicate_of(
		value, {_name_attribute(value): func(_original: Object) -> String: return copy_name}
	)


## Keeps the file saved as [param id] under another name, where nothing reads it, so the id is
## free: for a file that cannot be read but may be worth keeping.
func set_aside(id: StringName) -> Error:
	if not is_saved(id):
		return ERR_DOES_NOT_EXIST
	var path: String = _path_in(_saved_directory(), id)
	var aside: String = path + SET_ASIDE
	var number: int = 1
	while FileAccess.file_exists(aside):
		number += 1
		aside = path + SET_ASIDE + str(number)
	var error: Error = DirAccess.rename_absolute(path, aside)
	if error == OK:
		_refused.erase(id)
	return error


## Returns an id nothing kept has, nor any of [param taken], made from [param name]. With
## [param own], the id of what is named again, that one is free too.
func free_id(name: String, taken: Array[StringName] = [], own: StringName = &"") -> StringName:
	var plain: String = ""
	for letter: String in name.to_lower():
		plain += letter if StorageId.is_valid(letter) else "_"
	plain = plain.lstrip("_").rstrip("_")
	if plain.is_empty():
		plain = PLAIN_ID
	var number: int = 1
	while true:
		var ending: String = "" if number == 1 else "_%d" % number
		var id := StringName(plain.left(StorageId.MAX_LENGTH - ending.length()) + ending)
		# The disk is asked: to some, a file named in capitals is the same file.
		if id not in taken and (id == own or not has(id)):
			return id
		number += 1
	return &""


func _name_of(value: Object) -> String:
	return value.get(_name_attribute(value))


func _name_attribute(value: Object) -> StringName:
	return &"resource_name" if value is Resource else &"name"


## Puts [param found] in alphabetical order.
func _sort(found: Array[StringName]) -> void:
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))


func _saved_directory() -> String:
	return _directories[_directories.size() - 1]


func _path_in(directory: String, id: StringName) -> String:
	return directory.path_join("%s.%s" % [id, _store.extension])
