class_name LevelPictureLibrary
extends Node
## Given a level, returns its picture: an image file, in memory only while somebody shows it. A
## level with no picture, or changed since, has one drawn from its hole, saved, and loaded from
## then on. Until its turn comes it is there empty, and then it fills in place: at most one is
## drawn a frame, and none while a level is played, so the game never waits for them. The one asked
## for last is drawn first. What draws them is there only meanwhile. It is no FileLibrary, which is
## for texts: [LevelPictureStore] keeps the images. FRONT-07, ARC-34, ARC-35.
##
## [codeblock]
## photo.picture = level_picture_library.picture_of(level)
## [/codeblock]

## How many frames what draws them waits for one more: the strip asks for one a frame.
const _IDLE_FRAMES: int = 30

## The hole of the game: its biome and its sun show again after each picture, which has a ball
## like its own. Set by the Game.
var hole: Hole
## Whether no picture is drawn for now.
var is_paused: bool = false:
	set(value):
		is_paused = value
		if is_paused:
			_put_drawer_away()
## What reads and saves their files.
var store := LevelPictureStore.new()
## Returns a new LevelPicture, to draw the missing ones.
var make_drawer: Callable = func() -> LevelPicture: return LevelPicture.new()

## The missing ones, the next to draw last.
var _missing: Array[_Missing] = []
## What draws them, or null while none is drawn, and the hole it has.
var _drawer: LevelPicture
var _baked: StringName = &""
## How many frames it has had nothing to draw.
var _idle_frames: int = 0


func _process(_delta: float) -> void:
	if is_paused:
		return
	if not _missing.is_empty():
		_idle_frames = 0
		var next: _Missing = _missing.pop_back()
		_draw(next)
	elif _drawer != null:
		_idle_frames += 1
		if _idle_frames >= _IDLE_FRAMES:
			_put_drawer_away()


## Returns the picture of [param level], as the player first sees it: empty until it is drawn when
## it is missing, or null when its hole cannot be read.
func picture_of(level: Level) -> Texture2D:
	var name: String = store.name_of(level)
	if name.is_empty():
		push_warning("LevelPictureLibrary: '%s' has no hole to draw." % level.id)
		return null
	var picture: Texture2D = store.read(name)
	return picture if picture != null else _ask_for(level, name)


func _ask_for(level: Level, name: String) -> Texture2D:
	var asked: _Missing
	for missing: _Missing in _missing:
		if missing.name == name:
			asked = missing
	if asked == null:
		asked = _Missing.new(level, name)
	_missing.erase(asked)
	_missing.append(asked)
	return asked.picture


func _draw(missing: _Missing) -> void:
	var level: Level = missing.level
	# Its hole or its biome changed while it waited: the level has a new picture to be asked for.
	if store.name_of(level) != missing.name:
		return
	var hole_read: Parsed = store.holes.read(level.hole)
	var biome_read: Parsed = store.biomes.read(store.biome_of(level))
	if hole_read.value == null or biome_read.value == null:
		push_warning(
			(
				"LevelPictureLibrary: no picture of '%s'. %s%s"
				% [level.id, hole_read.error, biome_read.error]
			)
		)
		return
	if _drawer == null:
		_drawer = make_drawer.call()
		add_child(_drawer)
	# Baking a hole takes the longest, so levels in a row with the same one share it.
	if _baked != level.hole:
		var hole_data: HoleData = hole_read.value
		_drawer.show_hole(hole_data)
		_baked = level.hole
	_drawer.environment = level.environment
	_drawer.ball = hole.ball if hole else null
	var biome: BiomeConfig = biome_read.value
	var image: Image = _drawer.draw_under(biome)
	_drawer.put_back(null)
	_show_the_game_again()
	# Without a screen nothing is drawn.
	if image == null:
		return
	missing.picture.set_image(image)
	var error: Error = store.save(image, level, missing.name)
	if error != OK:
		push_warning("LevelPictureLibrary: %s not saved: %s." % [missing.name, error_string(error)])


func _put_drawer_away() -> void:
	if _drawer == null:
		return
	# It leaves at once: its sun switches the shadows of the whole game off as it does.
	remove_child(_drawer)
	_drawer.queue_free()
	_drawer = null
	_baked = &""
	_show_the_game_again()


func _show_the_game_again() -> void:
	if hole:
		hole.apply_biome(hole.biome)
		hole.apply_environment(hole.environment)


## A picture to draw: of which level, what it will be called, and the texture it fills.
class _Missing:
	extends RefCounted

	var level: Level
	var name: String
	var picture := ImageTexture.new()

	func _init(of_level: Level, called: String) -> void:
		level = of_level
		name = called
