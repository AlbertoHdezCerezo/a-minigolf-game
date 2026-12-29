class_name LevelEditorHolePreview
extends SubViewport
## Draws the pictures of the editor's cards: a hole, baked as the game bakes a hole, under a
## biome of its own, seen from the editor's angle. It starts with a small hole made for the
## palettes and the biomes, drawn once for each, so one looks on its card as it will on a
## level: its colours side by side, under its sky, with the painted light. Given a level's
## hole, it draws that level. The walls go down past the bottom of the picture, so they show
## how the biome darkens them and where its fog takes them.
##
## The colours of a biome reach every shader of the game at once (ARC-16), so one biome
## shows at a time: each picture is drawn on its own, between two frames of the game and
## never put on the screen, and whoever asks for pictures says the biome to put back
## afterwards. Its biome is there only while pictures are drawn: before the first one and
## after the game's biome is put back it writes nothing, and listens to nothing.
## EDIT-13, EDIT-18, ARC-21.

## The hole it starts with, and the tiles a hole is made of.
const HOLE: String = "res://resources/core/level_editor/palette_preview.json"
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const BIOME: PackedScene = preload("res://scenes/core/biome/biome.tscn")
## The size of a picture, in pixels: wider than tall, as the card it is shown on, and
## enough for the large one on a dense screen.
const SIZE: Vector2i = Vector2i(576, 360)
## How the camera looks at the hole: as the editor's view does when it opens.
const ELEVATION_DEGREES: float = 45.0
const YAW_DEGREES: float = 45.0
## The least depth the camera sees: a larger hole has more.
const _VIEW_DEPTH: float = 16.0
## How tall the view of a hole with no tiles is.
const _EMPTY_VIEW: float = 1.0
## What the screen is called where there is none, and so nothing is drawn.
const _NO_SCREEN: String = "headless"

## How much of the picture the hole takes, at most, without the walls under its box.
@export_range(0.1, 1.0, 0.01) var share: float = 0.62
## Whether the ground the hole's file gives it is part of that box. Without it only the
## tiles are, so a deep ground makes the hole no smaller.
@export var is_ground_framed: bool = true

var _camera: Camera3D = Camera3D.new()
var _biome: Biome
var _build: HoleBuild
## The room the hole takes, with the ground its file gives it or not, which the camera is
## pointed at. Its walls go on under it, out of the picture.
var _box: AABB
## The water of the hole. Its mirrors are drawn with each picture, and only then.
var _waters: Array[Water] = []


func _init() -> void:
	size = SIZE
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Nothing in a picture moves, and one may be drawn before the first step of the
	# physics: what is in it is where it is put at once, not glided to.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	add_child(_camera)
	# The sun gives a floor its full colour and casts no shadow from straight above. The
	# tones of the sides are the biome's own, as on a level.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees.x = -90.0
	add_child(sun)


func _ready() -> void:
	var parsed: Parsed = HoleData.store.load_from(HOLE)
	if parsed.value == null:
		push_error("The hole of the palettes' pictures is not read: %s" % parsed.error)
		return
	var hole: HoleData = parsed.value
	show_hole(hole)


## Has the pictures show [param hole] in place of the one before.
func show_hole(hole: HoleData) -> void:
	if _build != null:
		# It is there until the end of the frame, and the next picture may come before.
		_build.hide()
		_build.queue_free()
	# The camera is pointed at the hole and the ground its file gives it. Its walls go on
	# down from there, as deep as a level's can.
	var ground_depth: int = hole.ground_depth
	hole.ground_depth = HoleFormat.MAX_GROUND_DEPTH
	var build: HoleBuild = TileHoleBuilder.new(TILES).bake(hole)
	hole.ground_depth = ground_depth
	# A picture needs nothing for a ball to touch, but the cup, which is made of what it
	# senses the ball with. The build is not in the tree yet, so the bodies can go at once.
	for body: Node in build.find_children("*", "CollisionObject3D", true, false):
		if build.cup == null or not build.cup.is_ancestor_of(body):
			body.free()
	add_child(build)
	_build = build
	_box = build.playing_bounds
	if is_ground_framed:
		var ground: float = ground_depth * TILES.grid.height_step
		_box.position.y -= ground
		_box.size.y += ground
	_frame()
	_waters = build.waters
	# Left alone, a mirror is drawn on every frame of the game.
	_draw_mirrors_once()


## Returns a picture of the hole under [param biome], [param picture_size] pixels large,
## or null where nothing is drawn, as in a test with no screen. The game is left showing
## that biome: call [method put_back] after the last picture.
func draw_under(biome: BiomeConfig, picture_size: Vector2i = SIZE) -> Image:
	_show(biome)
	if size != picture_size:
		size = picture_size
		_frame()
	_draw_mirrors_once()
	if DisplayServer.get_name() == _NO_SCREEN:
		return null
	render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	return get_texture().get_image()


## Has the game show [param biome] again, the one it showed before the pictures: all of
## it, the parts it leaves out too. Given none, the game is left showing the biome of the
## last picture.
func put_back(biome: BiomeConfig) -> void:
	if _biome == null:
		return
	if biome != null:
		_biome.apply(biome)
	# What it wrote last stays, and with it gone nothing of it listens to that biome.
	_biome.queue_free()
	_biome = null


## Shows [param biome] in the biome of the pictures, made for the first of them: a biome
## shows what it has as it enters the tree, so it enters with what the picture needs.
func _show(biome: BiomeConfig) -> void:
	if _biome != null:
		_biome.apply(biome)
		return
	_biome = BIOME.instantiate()
	_biome.config = biome
	add_child(_biome)


## Points the camera at the middle of the hole's box from the editor's angle, far enough
## for all of the box to show in a picture of the size it has now.
func _frame() -> void:
	var box: AABB = _box
	var basis := Basis.from_euler(
		Vector3(deg_to_rad(-ELEVATION_DEGREES), deg_to_rad(YAW_DEGREES), 0.0)
	)
	var shown := Rect2()
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index) - box.get_center()
		var point := Vector2(corner.dot(basis.x), corner.dot(basis.y))
		shown = Rect2(point, Vector2.ZERO) if index == 0 else shown.expand(point)
	# The camera's size is how tall its view is.
	var height: float = maxf(shown.size.x * size.y / size.x, shown.size.y) / share
	_camera.size = height if height > 0.0 else _EMPTY_VIEW
	_camera.far = maxf(_VIEW_DEPTH, box.size.length() * 2.0)
	_camera.transform = Transform3D(basis, box.get_center() + basis.z * _camera.far * 0.5)
	# A picture may be drawn before the frame in which the camera would be told its place.
	_camera.force_update_transform()


## Has each water of the hole draw its mirror once more, as the camera sees now.
func _draw_mirrors_once() -> void:
	for water: Water in _waters:
		water.draw_once()
