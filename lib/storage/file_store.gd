@abstract class_name FileStore
extends RefCounted
## One kind of file on the disk: what its files end with, and how one is loaded and saved. A
## [TextStore] keeps data written as text, an [ImageStore] keeps images. A [FileLibrary] keeps many
## files of one kind, each under an id.

## What the names of its files end with, without the dot.
var extension: String:
	get:
		return _extension

var _extension: String


func _init(file_extension: String) -> void:
	_extension = file_extension


## Loads the file at [param path]. The result holds the value, or the reason it was refused.
@abstract func load_from(path: String) -> Parsed


## Saves [param value] at [param path], making its folder if needed. A value that is not of this
## kind is not saved: ERR_INVALID_DATA. The file is written beside the old one and then takes its
## place, so a save that fails loses nothing.
func save_to(value: Variant, path: String) -> Error:
	var bytes: PackedByteArray = _bytes_of(value)
	if bytes.is_empty():
		return ERR_INVALID_DATA
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var draft: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	error = file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(draft, path)
	if error != OK:
		DirAccess.remove_absolute(draft)
	return error


## Whether there is a file at [param path].
func has_file(path: String) -> bool:
	return FileAccess.file_exists(path)


## Deletes the file at [param path].
func delete_file(path: String) -> Error:
	return DirAccess.remove_absolute(path)


## The names of its files in [param directory], or none when there is no such folder.
func files_in(directory: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(directory):
		return found
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == _extension:
			found.append(file)
	return found


## Returns what is written in the file of [param value], or nothing when it cannot be saved.
@abstract func _bytes_of(value: Variant) -> PackedByteArray
