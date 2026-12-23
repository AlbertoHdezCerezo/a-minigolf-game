class_name LevelEditorBiomes
extends RefCounted
## The editor's biomes: which ones there are, picking the level's as an edit that undoes,
## and making, changing and deleting the person's own. A biome that ships with the game is
## never changed: a new biome starts as a copy of the level's.

## The biomes there are, or their names, changed.
signal list_changed

const NEW_ID: StringName = &"custom"
const NEW_NAME: String = "Custom"

## Where the biomes are kept.
var library: BiomeLibrary = BiomeLibrary.new()
## The biome being changed, or null. Its values are shown as they change.
var draft: BiomeConfig

var _session: LevelEditorSession
var _ids: Array[StringName] = []
var _labels: PackedStringArray = []
var _skies: Array[PackedColorArray] = []
var _draft_id: StringName


func _init(session: LevelEditorSession) -> void:
	_session = session


## Reads which biomes there are, and their names.
func refresh() -> void:
	_ids = library.ids()
	_labels = PackedStringArray()
	_skies = []
	for id: StringName in _ids:
		_labels.append(library.name_of(id))
		_skies.append(_sky_of(library.read(id).biome))
	list_changed.emit()


## The names of the biomes, in the order they are picked by.
func get_labels() -> PackedStringArray:
	return _labels


## The sky of each biome, as its top, centre and bottom colours: what its swatch shows. The
## biome being changed shows as it is now.
func get_skies() -> Array[PackedColorArray]:
	var skies: Array[PackedColorArray] = _skies.duplicate()
	var changing: int = _ids.find(_draft_id)
	if draft != null and changing >= 0:
		skies[changing] = _sky_of(draft)
	return skies


## Which of the biomes the level is shown in, or -1 when it is none of them.
func get_picked() -> int:
	return _ids.find(_session.level.biome)


## Whether the level's biome is one of the person's own, which can be changed and deleted.
func can_change() -> bool:
	return library.is_saved(_session.level.biome)


## Whether the biome being changed is still the level's: an undo can take it away.
func is_changing_the_levels() -> bool:
	return draft != null and _draft_id == _session.level.biome


## Shows the level in the biome at [param index] of the list, as one step of undo.
func pick(index: int) -> void:
	if index < 0 or index >= _ids.size() or _ids[index] == _session.level.biome:
		return
	_set_biome(_ids[index], "Biome")


## Makes a biome of the person's own, a copy of the level's, and shows the level in it, as
## one step of undo. Returns its id, or an empty one when it could not be saved.
func make_new() -> StringName:
	var source: BiomeFile = library.read(_session.level.biome)
	if source.biome == null:
		source = library.read(BiomeLibrary.DEFAULT)
	if source.biome == null:
		return &""
	var id: StringName = library.free_id(NEW_ID)
	source.biome.resource_name = String(id).capitalize()
	if library.save(id, source.biome) != OK:
		return &""
	refresh()
	_set_biome(id, "New biome")
	return id


## Starts changing the level's biome, when it is one of the person's own. Returns the
## biome to change, or null.
func start_changing() -> BiomeConfig:
	if not can_change():
		return null
	var file: BiomeFile = library.read(_session.level.biome)
	if file.biome == null:
		return null
	draft = file.biome
	_draft_id = _session.level.biome
	return draft


## Writes the biome being changed to its file.
func save() -> Error:
	if draft == null:
		return ERR_UNCONFIGURED
	return library.save(_draft_id, draft)


## Saves the biome being changed and leaves it.
func stop_changing() -> void:
	if draft == null:
		return
	save()
	draft = null
	_draft_id = &""
	refresh()


## Deletes the level's biome, when it is one of the person's own, and shows the level in
## the first biome of the game, as one step of undo.
func delete() -> void:
	var id: StringName = _session.level.biome
	if not library.is_saved(id):
		return
	if id == _draft_id:
		draft = null
		_draft_id = &""
	if library.delete(id) != OK:
		return
	refresh()
	_set_biome(BiomeLibrary.DEFAULT, "Delete biome")


func _set_biome(id: StringName, label: String) -> void:
	var edit: LevelEdit = _session.begin(label)
	edit.set_biome(id)
	_session.commit(edit)


func _sky_of(biome: BiomeConfig) -> PackedColorArray:
	if biome == null or biome.sky == null:
		return PackedColorArray([Color.GRAY, Color.GRAY, Color.GRAY])
	return PackedColorArray([biome.sky.top_color, biome.sky.center_color, biome.sky.bottom_color])
