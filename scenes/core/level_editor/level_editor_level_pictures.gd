class_name LevelEditorLevelPictures
extends Node
## Makes the pictures of the levels for their cards. A picture is the level itself: baked
## as the game bakes it, under the sky and the light of its own biome, seen from the
## editor's angle in a small view of its own. So a level looks on its card as it does when
## it is opened.
##
## The colours of a biome reach every surface of the game at once (see
## BiomeShaderParameters), so a picture is drawn alone: the biome of its level is shown,
## the small view is drawn on the spot, and the colours the game had are put back before
## the game draws its next frame. One picture is made per frame; `picture_made` says when.

## The picture asked for under [param key] is made.
signal picture_made(key: String)

const BIOME: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")
## How many pixels of the picture there are for each unit of the card it is shown on.
const SHARPNESS: int = 2
## How much of the picture's width and of its height the level may take.
const WIDTH_SHARE: float = 0.84
const HEIGHT_SHARE: float = 0.8
## How many tiles high the picture of the smallest level is: a level of one tile does not
## fill its card.
const SMALLEST_VIEW: float = 4.5
## How far under its lowest tile a level is shown, in tiles: the ground goes on below.
const GROUND_SHOWN: float = 2.0

const _VIEW_DEPTH: float = 80.0

## The tiles the levels are made of.
var tileset: CourseTileset
## The size of a picture on its card.
var picture_size: Vector2 = Vector2(262.0, 150.0):
	set(value):
		picture_size = value
		if _view != null:
			_view.size = Vector2i(picture_size * SHARPNESS)

var _made: Dictionary[String, Texture2D] = {}
## The pictures asked for and not made yet, with the level and the biome of each.
var _waiting: Array[String] = []
var _levels: Dictionary[String, LevelData] = {}
var _biomes: Dictionary[String, BiomeConfig] = {}
var _view: SubViewport
var _camera: Camera3D
var _biome: Biome
## Whether pictures can be made at all: not without a screen.
var _can_draw: bool = DisplayServer.get_name() != "headless"


func _ready() -> void:
	_view = SubViewport.new()
	_view.name = &"View"
	_view.own_world_3d = true
	_view.size = Vector2i(picture_size * SHARPNESS)
	_view.msaa_3d = Viewport.MSAA_4X
	# A picture is one frame drawn on the spot: nothing in it glides between two ticks,
	# so what stands in the view is where it is as soon as it is put there.
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _VIEW_DEPTH
	_view.add_child(_camera)
	set_process(not _waiting.is_empty())


func _process(_delta: float) -> void:
	if _waiting.is_empty():
		set_process(false)
		return
	var key: String = _waiting.pop_front()
	var picture: Texture2D = _draw(_levels[key], _biomes[key])
	_levels.erase(key)
	_biomes.erase(key)
	if picture != null:
		_made[key] = picture
		picture_made.emit(key)


## The picture kept under [param key], or null when it is not made yet: it is then made of
## [param level] in the colours of [param biome], and `picture_made` says when.
func texture_of(key: String, level: LevelData, biome: BiomeConfig) -> Texture2D:
	if _made.has(key):
		return _made[key]
	if _can_draw and tileset != null and biome != null and not _waiting.has(key):
		_waiting.append(key)
		_levels[key] = level
		_biomes[key] = biome
		set_process(true)
	return null


## Forgets every picture: the levels they were drawn of changed.
func forget() -> void:
	_made.clear()
	_waiting.clear()
	_levels.clear()
	_biomes.clear()


## How many pictures are asked for and not made yet.
func get_waiting_count() -> int:
	return _waiting.size()


## How much of the world the camera shows, as the height of its view, for [param box] to
## fit a picture [param aspect] times as wide as it is high. It is never under
## [param smallest], so a small level stays small.
static func view_size(box: AABB, aspect: float, smallest: float) -> float:
	var seen: Rect2 = LevelEditorTileThumbnails.seen(box)
	var fitting: float = maxf(seen.size.x / (aspect * WIDTH_SHARE), seen.size.y / HEIGHT_SHARE)
	return maxf(fitting, smallest)


## Where the camera stands and how it is turned to show [param box] in the middle of the
## picture, from the editor's angle.
static func view_from(box: AABB) -> Transform3D:
	var basis: Basis = LevelEditorTileThumbnails.view_basis()
	var middle: Vector2 = LevelEditorTileThumbnails.seen(box).get_center()
	var back: float = -INF
	for index: int in 8:
		back = maxf(back, box.get_endpoint(index).dot(basis.z))
	return Transform3D(
		basis, basis.x * middle.x + basis.y * middle.y + basis.z * (back + _VIEW_DEPTH * 0.5)
	)


## Draws [param level] in [param biome] and returns the picture, or null for a level with
## nothing to show.
func _draw(level: LevelData, biome: BiomeConfig) -> Texture2D:
	var course: Course = LevelCourseBuilder.new(tileset).build(level)
	if course.playing_bounds.size == Vector3.ZERO:
		course.free()
		return null
	# The game's colours and its sky, to put back: showing a biome changes them everywhere.
	var before: Dictionary[StringName, Variant] = {}
	for parameter: StringName in Parameters.ALL:
		before[parameter] = Parameters.read(parameter)
	var sky: ShaderMaterial = BiomeSky.ENVIRONMENT.sky.sky_material
	var sky_before: Dictionary[StringName, Variant] = {}
	for uniform: StringName in BiomeSky.UNIFORMS:
		sky_before[uniform] = sky.get_shader_parameter(uniform)
	_show_biome(biome)
	_view.add_child(course)
	var tile: float = tileset.grid.tile_size
	var box: AABB = course.playing_bounds
	box.position.y -= tile * GROUND_SHOWN
	box.size.y += tile * GROUND_SHOWN
	_camera.transform = view_from(box)
	_camera.size = view_size(box, picture_size.x / picture_size.y, tile * SMALLEST_VIEW)
	# The waters' mirrors see as the camera does now, not as the next frame would tell them.
	for water: Water in course.waters:
		water.aim_mirror()
	# The view is drawn before the frame ends: the camera and the sun are told where they
	# stand now, and not when the frame would have told them.
	for moved: Node in _view.find_children("*", "Node3D", true, false):
		(moved as Node3D).force_update_transform()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Drawn now and not shown: the window keeps the frame it has until the colours are back.
	RenderingServer.force_draw(false)
	var image: Image = _view.get_texture().get_image()
	_view.remove_child(course)
	course.queue_free()
	_biome.apply(null)
	for parameter: StringName in before:
		if before[parameter] != null:
			Parameters.write(parameter, before[parameter])
	for uniform: StringName in sky_before:
		sky.set_shader_parameter(uniform, sky_before[uniform])
	if image == null or image.is_empty():
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Shows [param biome] in the small view: its sky, its sun, its shadows and its colours.
func _show_biome(biome: BiomeConfig) -> void:
	if _biome == null:
		_biome = BIOME.instantiate()
		# The editor's round sky, as when the level is opened.
		_biome.sky_roundness = 1.0
		_biome.apply(biome)
		_view.add_child(_biome)
	else:
		_biome.apply(biome)
