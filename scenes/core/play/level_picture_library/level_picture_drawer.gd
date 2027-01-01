class_name LevelPictureDrawer
extends Node
## Draws the pictures a [LevelPictureLibrary] misses, each from the hole of its level, and gives
## them to it to keep: at most one a frame, and none while a level is played, so the game never
## waits for them. What draws them is there only meanwhile. FRONT-07, ARC-34, ARC-35.

## How many frames what draws them waits for one more: the strip asks for one a frame.
const _IDLE_FRAMES: int = 30

## The library whose missing pictures it draws. Set by the Game.
var library: LevelPictureLibrary
## The hole of the game: its biome and its sun show again after each picture, which has a ball
## like its own. Set by the Game.
var hole: Hole
## Whether no picture is drawn for now.
var is_paused: bool = false:
	set(value):
		is_paused = value
		if is_paused:
			_put_level_picture_away()
## Returns a new LevelPicture, to draw the missing ones.
var make_level_picture: Callable = func() -> LevelPicture: return LevelPicture.new()

## What draws them, or null while none is drawn, and the hole it has.
var _level_picture: LevelPicture
var _baked: StringName = &""
## How many frames it has had nothing to draw.
var _idle_frames: int = 0


func _process(_delta: float) -> void:
	if is_paused:
		return
	var missing: LevelPictureLibrary.Missing = library.take_missing()
	if missing != null:
		_idle_frames = 0
		_draw(missing)
	elif _level_picture != null:
		_idle_frames += 1
		if _idle_frames >= _IDLE_FRAMES:
			_put_level_picture_away()


func _draw(missing: LevelPictureLibrary.Missing) -> void:
	var level: Level = missing.level
	var hole_read: Parsed = library.holes.read(level.hole)
	var biome_read: Parsed = library.biomes.read(library.biome_of(level))
	if hole_read.value == null or biome_read.value == null:
		push_warning(
			(
				"LevelPictureDrawer: no picture of '%s'. %s%s"
				% [level.id, hole_read.error, biome_read.error]
			)
		)
		return
	if _level_picture == null:
		_level_picture = make_level_picture.call()
		add_child(_level_picture)
	# Baking a hole takes the longest, so levels in a row with the same one share it.
	if _baked != level.hole:
		var hole_data: HoleData = hole_read.value
		_level_picture.show_hole(hole_data)
		_baked = level.hole
	_level_picture.environment = level.environment
	_level_picture.ball = hole.ball if hole else null
	var biome: BiomeConfig = biome_read.value
	var image: Image = _level_picture.draw_under(biome)
	_level_picture.put_back(null)
	_show_the_game_again()
	# Without a screen nothing is drawn.
	if image == null:
		return
	missing.picture.set_image(image)
	var error: Error = library.add_picture(level, image)
	if error != OK:
		push_warning("LevelPictureDrawer: %s not saved: %s." % [missing.id, error_string(error)])


func _put_level_picture_away() -> void:
	if _level_picture == null:
		return
	# It leaves at once: its sun switches the shadows of the whole game off as it does.
	remove_child(_level_picture)
	_level_picture.queue_free()
	_level_picture = null
	_baked = &""
	_show_the_game_again()


func _show_the_game_again() -> void:
	if hole:
		hole.apply_biome(hole.biome)
		hole.apply_environment(hole.environment)
