class_name LevelEditorHolePreview
extends HolePicture
## Draws the pictures of the editor's cards: a hole under a biome of its own, seen from the
## editor's angle. It starts with a small hole made for the palettes and the biomes, drawn once
## for each, so one looks on its card as it will on a level: its colours side by side, under its
## sky, with the painted light. Given a level's hole, it draws that level. The walls go down past
## the bottom of the picture, so they show how the biome darkens them and where its fog takes
## them. EDIT-13, EDIT-18, ARC-21.

## The hole it starts with.
const HOLE: String = "res://resources/core/level_editor/palette_preview.json"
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

## How much of the picture the hole takes, at most, without the walls under its box.
@export_range(0.1, 1.0, 0.01) var share: float = 0.62
## Whether the ground the hole's file gives it is part of that box. Without it only the
## tiles are, so a deep ground makes the hole no smaller.
@export var is_ground_framed: bool = true

var _camera: Camera3D = Camera3D.new()
## How deep the ground the hole's file gives it goes, in steps. Its walls go on under it, out of
## the picture.
var _ground_depth: int = 0


func _init() -> void:
	super()
	size = SIZE
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	add_child(_camera)
	# The sun gives a floor its full colour. It has to cast shadows for that: without, a floor
	# in a game that has a sun is drawn as if in the shade. From straight above they fall only
	# under what stands over a floor, such as the walls of a bridge. The tones of the sides are
	# the biome's own, as on a level.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees.x = -90.0
	sun.shadow_enabled = true
	add_child(sun)


func _ready() -> void:
	var parsed: Parsed = HoleData.store.load_from(HOLE)
	if parsed.value == null:
		push_error("The hole of the palettes' pictures is not read: %s" % parsed.error)
		return
	var hole: HoleData = parsed.value
	show_hole(hole)


func draw_under(biome: BiomeConfig, picture_size: Vector2i = SIZE) -> Image:
	return super(biome, picture_size)


## The camera is pointed at the hole and the ground its file gives it. Its walls go on down
## from there, as deep as a level's can.
func _bake(hole: HoleData) -> HoleBuild:
	_ground_depth = hole.ground_depth
	hole.ground_depth = HoleFormat.MAX_GROUND_DEPTH
	var build: HoleBuild = super(hole)
	hole.ground_depth = _ground_depth
	return build


## Points the camera at the middle of the hole's box from the editor's angle, far enough
## for all of the box to show in a picture of the size it has now.
func _frame() -> void:
	var box: AABB = _build.playing_bounds if _build != null else AABB()
	if is_ground_framed:
		var ground: float = _ground_depth * TILES.grid.height_step
		box.position.y -= ground
		box.size.y += ground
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
