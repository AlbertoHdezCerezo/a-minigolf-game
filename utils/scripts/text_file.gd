class_name TextFile
extends RefCounted
## Writes a text file so that a write that fails loses nothing: the text is written beside
## the old file and then takes its place.
##
## [codeblock]
## var error: Error = TextFile.write("user://levels/first.json", text)
## [/codeblock]

## What a file being written is called until it takes the place of the old one.
const DRAFT_SUFFIX: String = ".tmp"


## Writes [param text] at [param path], making its folder if needed. When it fails the old
## file, if there was one, is as it was.
static func write(path: String, text: String) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var draft: String = path + DRAFT_SUFFIX
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(draft, path)
