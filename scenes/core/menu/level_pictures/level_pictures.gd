class_name LevelPictures
extends Node
## The pictures of the levels, drawn from their holes and kept. One is there at once, empty, and
## fills in place when its turn comes: at most one a frame, and none while a level is played, so
## the game never waits for them. The one asked for last is drawn first, and only the ones asked
## for last are kept: ask again for one that comes back into view. When the file of a hole or of a
## biome changes, so do the pictures that show it. FRONT-07, ARC-34, ARC-35.
##
## [codeblock]
## photo.picture = pictures.picture_of(level)
## [/codeblock]

## The most pictures that are kept, at about 1 MB each.
const MAX_KEPT: int = 24

## The hole of the game: its biome and its sun show again after each picture, which has a ball
## like its own. Set by the Game.
var hole: Hole
## Whether no picture is drawn for now. As it ends, every picture is looked at again.
var is_paused: bool = false:
	set(value):
		if is_paused and not value:
			_to_look_at.assign(_entries.values())
		is_paused = value
## Where the biomes are.
var biomes := BiomeLibrary.new()
## Where the holes are: a level is the same for everybody, so it has the one that ships with the
## game (LVL-06).
var holes := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))
## What draws them.
var drawer: LevelPicture = LevelPicture.new()

## The pictures by what they show, the one asked for last at the end: levels that look the same
## share one.
var _entries: Dictionary[String, _Entry] = {}
## The ones to look at, the next one last, and to draw if they are not as their files are.
var _to_look_at: Array[_Entry] = []
## The hole the drawer has, by the mark of its file.
var _baked: String = ""


func _ready() -> void:
	add_child(drawer)


func _process(_delta: float) -> void:
	if is_paused or _to_look_at.is_empty():
		return
	var entry: _Entry = _to_look_at.pop_back()
	if _look_again_at(entry):
		_draw(entry)


## Returns the picture of [param level], as the player first sees it: empty until it is drawn.
## It changes in place, and stays the same texture for as long as it is kept.
func picture_of(level: Level) -> Texture2D:
	var key: String = _key_of(level)
	var entry: _Entry = _entries.get(key)
	var is_waiting: bool = entry == null or _to_look_at.has(entry)
	if entry == null:
		entry = _Entry.new(level)
	# To the end of both.
	_entries.erase(key)
	_entries[key] = entry
	if is_waiting:
		_to_look_at.erase(entry)
		_to_look_at.append(entry)
	_drop_the_oldest()
	return entry.picture


## Whoever still shows a dropped picture keeps it as it is.
func _drop_the_oldest() -> void:
	while _entries.size() > MAX_KEPT:
		var oldest: String = _entries.keys()[0]
		_to_look_at.erase(_entries[oldest])
		_entries.erase(oldest)


## Returns what tells how [param level] looks: its hole, its biome, and its sun and wind.
func _key_of(level: Level) -> String:
	var parts: Dictionary = {}
	if level.environment != null:
		for name: StringName in LevelEnvironmentConfig.PARTS:
			var part: EditableConfig = level.environment.get(name)
			if part != null:
				parts[name] = ConfigValues.of(part)
	return "%s|%s|%s" % [level.hole, level.biome, parts]


## Reads the files of [param entry] that changed, and returns whether it has to be drawn. One
## whose hole or biome cannot be read stays as it is until its file changes.
func _look_again_at(entry: _Entry) -> bool:
	var hole_path: String = holes.path_of(entry.level.hole)
	var hole_mark: String = _mark_of(hole_path)
	var is_hole_changed: bool = hole_mark != entry.hole_mark
	if is_hole_changed:
		entry.hole_mark = hole_mark
		var parsed: Parsed = HoleData.store.load_from(hole_path)
		if parsed.value == null:
			push_warning("LevelPictures: no hole '%s'. %s" % [entry.level.hole, parsed.error])
		entry.hole = parsed.value
	if entry.hole == null:
		return false
	var biome_path: String = _biome_path_of(entry)
	var biome_mark: String = _mark_of(biome_path)
	if not is_hole_changed and biome_mark == entry.biome_mark:
		return false
	entry.biome_mark = biome_mark
	var biome: Parsed = BiomeConfig.store.load_from(biome_path)
	if biome.value == null:
		push_warning("LevelPictures: %s is not a biome. %s" % [biome_path, biome.error])
		return false
	entry.biome = biome.value
	return true


## The biome a level is played in: its own, or its hole's, or the default one when there is none.
func _biome_path_of(entry: _Entry) -> String:
	var id: StringName = entry.level.biome if entry.level.biome else entry.hole.biome
	var path: String = biomes.path_of(id)
	return path if not path.is_empty() else biomes.path_of(BiomeLibrary.DEFAULT)


## What tells a file from the same one changed: the files that ship have no time of their own.
func _mark_of(path: String) -> String:
	return FileAccess.get_md5(path)


func _draw(entry: _Entry) -> void:
	# Baking a hole takes the longest, so levels in a row with the same one share it.
	if _baked != entry.hole_mark:
		drawer.show_hole(entry.hole)
		_baked = entry.hole_mark
	drawer.environment = entry.level.environment
	drawer.ball = hole.ball if hole else null
	var image: Image = drawer.draw_under(entry.biome)
	drawer.put_back(null)
	if hole:
		hole.apply_biome(hole.biome)
		hole.apply_environment(hole.environment)
	# Without a screen nothing is drawn.
	if image != null:
		entry.picture.set_image(image)


## A picture, what it shows, and how the files it was drawn from were.
class _Entry:
	extends RefCounted

	## The mark of a file before it is read: one that is not there has an empty one.
	const _NOT_READ: String = "?"

	var level: Level
	var picture := ImageTexture.new()
	var hole: HoleData
	var biome: BiomeConfig
	var hole_mark: String = _NOT_READ
	var biome_mark: String = ""

	func _init(of_level: Level) -> void:
		level = of_level
