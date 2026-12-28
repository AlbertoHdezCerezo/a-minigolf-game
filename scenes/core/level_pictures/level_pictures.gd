class_name LevelPictures
extends Node
## Takes pictures of a level from the level itself: the whole hole as it is first seen, in any
## biome. The sun and the colours of a biome are the same for everything on screen, so only the
## hole in place can be taken: it is dressed, taken and dressed back within one frame, before
## anything of it shows. FRONT-07, ARC-34.

## The display the engine has when it runs without a screen.
const _NO_SCREEN: String = "headless"

## How much of a picture is left free on each side of the hole.
@export_range(0.0, 0.4, 0.01) var margin: float = 0.05
## The side of a picture, in pixels.
@export_range(32, 1024, 1) var side: int = 360

## What holds the picture of the screen, while there is one.
var _screen: SubViewport


## Returns a square picture of [param level] in each of [param biomes], by their ids. It leaves the
## level in its place and out of the menu's fog.
func take(level: Level, biomes: Array[StringName]) -> Array[Texture2D]:
	_bring_out(level)
	var viewport: SubViewport = _open_viewport(Vector2i.ONE * side)
	var camera: Camera3D = _add_camera(viewport, level)
	var screen := DeviceScreen.new(viewport.size, Rect2(Vector2.ZERO, viewport.size))
	(
		CameraFrameSettings
		. to_fit_bounds(
			level.course.playing_bounds, level.camera_rig.get_elevation(), screen, margin
		)
		. apply_to(camera)
	)
	var was: BiomeConfig = level.biome
	var library := BiomeLibrary.new()
	var pictures: Array[Texture2D] = []
	for biome: StringName in biomes:
		var parsed: Parsed = BiomeConfig.store.load_from(library.path_of(biome))
		if parsed.value == null:
			push_warning("LevelPictures: no biome '%s'. %s" % [biome, parsed.error])
		else:
			var dressed: BiomeConfig = parsed.value
			level.apply_biome(dressed)
			_bring_out(level)
		pictures.append(_draw(viewport))
	level.apply_biome(was)
	viewport.queue_free()
	return pictures


## Returns a picture of the screen of [param level] as it is now, without what lies over it. It
## never leaves the graphics card, so it costs one more drawing of the level, and it lasts until
## [method let_go_of_screen].
func hold_screen(level: Level) -> Texture2D:
	let_go_of_screen()
	_screen = _open_viewport(get_tree().root.size)
	_add_camera(_screen, level)
	RenderingServer.force_draw(false)
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return _screen.get_texture()


## Drops the picture of the screen.
func let_go_of_screen() -> void:
	if _screen:
		_screen.queue_free()
		_screen = null


func _bring_out(level: Level) -> void:
	level.show_behind_menu(0.0, Vector2.ZERO, 0.0, 0.0)


func _open_viewport(size: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.world_3d = get_viewport().find_world_3d()
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	return viewport


## Adds a camera to [param viewport] that sees what the one of [param level] does.
func _add_camera(viewport: SubViewport, level: Level) -> Camera3D:
	var camera := Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(camera)
	level.camera_rig.copy_view_to(camera)
	camera.force_update_transform()
	return camera


## Draws a frame that never reaches the screen, and returns what [param viewport] saw in it.
func _draw(viewport: SubViewport) -> Texture2D:
	# Without a screen nothing is drawn, and there is no picture to read.
	if DisplayServer.get_name() == _NO_SCREEN:
		return null
	RenderingServer.force_draw(false)
	return ImageTexture.create_from_image(viewport.get_texture().get_image())
