class_name ImageStore
extends FileStore
## Images on the disk, as PNG files. One is saved as an [Image] and loaded as a [Texture2D], which
## Godot keeps for as long as somebody has it. One that ships with the game is imported, small in
## memory: it is saved with [method save_to_import], and an exported game has only what Godot made
## of it.

## What the name of an image ends with.
const EXTENSION: String = "png"
## What Godot calls the file that says how it imports another.
const _IMPORT_EXTENSION: String = "import"
## How an image is imported: compressed for the GPU in high quality, which is BPTC on computers and
## ASTC on phones. The settings left out are Godot's own.
const _IMPORT_SETTINGS: Dictionary[String, Variant] = {
	"compress/mode": 2,
	"compress/high_quality": true,
	"detect_3d/compress_to": 0,
}
## What Godot calls the two compressions.
const _COMPRESSIONS: Array[String] = ["bptc", "astc"]


func _init() -> void:
	super(EXTENSION)


## Loads the image at [param path] as a Texture2D. The result holds it, or the reason it was
## refused.
func load_from(path: String) -> Parsed:
	if ResourceLoader.has_cached(path):
		return Parsed.of(ResourceLoader.get_cached_ref(path))
	var has_image: bool = FileAccess.file_exists(path)
	if _is_imported(path) and (_shows_compressed() or not has_image):
		var imported: Texture2D = load(path)
		if imported == null:
			return Parsed.refused("The image at %s cannot be loaded." % path)
		return Parsed.of(imported)
	if not has_image:
		return Parsed.refused("There is no file at %s." % path)
	return _read_image(path)


## Saves [param value], an Image. What was loaded from the old file stays as it is with who has it.
func save_to(value: Variant, path: String) -> Error:
	var error: Error = super(value, path)
	if error == OK:
		_forget(path)
	return error


## Saves [param image] at [param path], a file of the project, with how Godot imports it the next
## time the project is opened.
func save_to_import(image: Image, path: String) -> Error:
	var error: Error = save_to(image, path)
	if error != OK:
		return error
	var settings := ConfigFile.new()
	settings.set_value("remap", "importer", "texture")
	for setting: String in _IMPORT_SETTINGS:
		settings.set_value("params", setting, _IMPORT_SETTINGS[setting])
	return settings.save(_import_path_of(path))


## An exported game has no file for an imported image, only what Godot made of it.
func has_file(path: String) -> bool:
	return super(path) or _is_imported(path)


func delete_file(path: String) -> Error:
	if FileAccess.file_exists(_import_path_of(path)):
		DirAccess.remove_absolute(_import_path_of(path))
	_forget(path)
	return super(path)


func files_in(directory: String) -> PackedStringArray:
	var found: PackedStringArray = super(directory)
	if not DirAccess.dir_exists_absolute(directory):
		return found
	for file: String in DirAccess.get_files_at(directory):
		var image: String = file.trim_suffix(".%s" % _IMPORT_EXTENSION)
		if image == file or image in found or image.get_extension() != EXTENSION:
			continue
		if _is_imported(directory.path_join(image)):
			found.append(image)
	return found


## The next time the file is loaded, it is read again.
func _forget(path: String) -> void:
	if ResourceLoader.has_cached(path):
		ResourceLoader.get_cached_ref(path).resource_path = ""


func _bytes_of(value: Variant) -> PackedByteArray:
	if value is not Image:
		return PackedByteArray()
	var image: Image = value
	return PackedByteArray() if image.is_empty() else image.save_png_to_buffer()


## One just saved in the project only has its settings: Godot says it is there, and cannot load it.
func _is_imported(path: String) -> bool:
	var settings := ConfigFile.new()
	return (
		FileAccess.file_exists(_import_path_of(path))
		and settings.load(_import_path_of(path)) == OK
		and settings.has_section_key("remap", "type")
		and ResourceLoader.exists(path)
	)


## Whether the GPU takes an imported image as it is. On a Mac the Compatibility renderer knows
## neither compression: Godot would unpack it, with a warning each time, to what the image is.
func _shows_compressed() -> bool:
	return _COMPRESSIONS.any(RenderingServer.has_os_feature)


## One just saved in the project is not imported yet, and one saved on the device never is.
func _read_image(path: String) -> Parsed:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return Parsed.refused("The file at %s is not an image." % path)
	var texture := ImageTexture.create_from_image(image)
	texture.take_over_path(path)
	return Parsed.of(texture)


func _import_path_of(path: String) -> String:
	return "%s.%s" % [path, _IMPORT_EXTENSION]
