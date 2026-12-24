class_name LevelEditorTileThumbnails
extends Node
## Makes the small pictures of the tiles for the pencil's picker. A picture is the tile
## itself: a level of that one tile, baked as the game bakes a level, seen from the
## editor's angle in a small view of its own, with nothing behind it. So a tile looks in
## the picker as it will on the grid, in the colours of the biome and turned the way it is
## turned.
##
## It is cheap: one small view for every picture, one tile baked and drawn per frame, and
## each picture kept in `pictures` until `forget` is called because the colours changed. A
## picture that is not made yet is asked for with `texture_of`, and `thumbnail_made` says
## when it is.

## The picture of the tile called [param tile_id], turned [param turns], is made.
signal thumbnail_made(tile_id: StringName, turns: int)

## The side of a picture, in pixels: four times its side in the picker, so it is smooth
## when it is shown small.
const SIDE: int = 168
## How much of a picture's width a tile of one cell takes, how much of its height the
## tallest tile may take, and how far above the picture's bottom every tile stands.
const WIDTH_SHARE: float = 22.0 / 30.0
const HEIGHT_SHARE: float = 28.0 / 30.0
const BOTTOM_SHARE: float = 1.1 / 30.0

const _VIEW_DEPTH: float = 8.0

## The tiles the pictures are of.
var tileset: CourseTileset
## The pictures made so far, each by its key: the tile's id, a space and its turns. A maker
## given the pictures of the one before it does not make them again.
var pictures: Dictionary[String, Texture2D] = {}

## The pictures asked for and not made yet, each by its key.
var _waiting: Array[String] = []
## The key of the picture being drawn this frame, or empty.
var _drawing: String = ""
var _view: SubViewport
var _camera: Camera3D
var _course: Course
## Whether pictures can be made at all: not without a screen.
var _can_draw: bool = DisplayServer.get_name() != "headless"


func _ready() -> void:
	_view = SubViewport.new()
	_view.name = &"View"
	_view.size = Vector2i(SIDE, SIDE)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _VIEW_DEPTH
	# Nothing behind the tile, whatever the project draws behind its scenes.
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_CLEAR_COLOR
	_view.add_child(_camera)
	# The biome's surfaces show their full colour only in the sun: see the painted light.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees.x = -90.0
	_view.add_child(sun)
	set_process(not _waiting.is_empty())


func _process(_delta: float) -> void:
	if not _drawing.is_empty():
		_keep_drawn()
	if _waiting.is_empty():
		_stage(null)
		set_process(false)
		return
	_drawing = _waiting.pop_front()
	var tile: CourseTile = tileset.find(_tile_of(_drawing)) if tileset != null else null
	if tile == null:
		_drawing = ""
		return
	_stage(one_tile_level(tile, _turns_of(_drawing)))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The picture of the tile called [param tile_id] turned [param turns] quarter turns, or
## null when it is not made yet: it is then made, and `thumbnail_made` says when.
func texture_of(tile_id: StringName, turns: int) -> Texture2D:
	var key: String = _key(tile_id, turns)
	if pictures.has(key):
		return pictures[key]
	if _can_draw and not _waiting.has(key) and _drawing != key:
		_waiting.append(key)
		set_process(true)
	return null


## Forgets every picture: the colours they were drawn in changed.
func forget() -> void:
	pictures.clear()
	_waiting.clear()
	_drawing = ""


## How many pictures are asked for and not made yet.
func get_waiting_count() -> int:
	return _waiting.size() + (0 if _drawing.is_empty() else 1)


## A level of [param tile] alone, turned [param turns] quarter turns, with no walls on its
## edges and a thin slab of ground under it.
static func one_tile_level(tile: CourseTile, turns: int) -> LevelData:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(tile.id, turns))
	for cell: Vector2i in tile.cells_at(turns):
		level.set_ground(cell, false)
	return level


## How much of the world the camera shows, as the height of its view, to hold [param box]:
## a tile of one cell takes the same share of every picture, and a box that would not fit
## is shown smaller.
static func view_size(box: AABB) -> float:
	var shown: Rect2 = seen(box)
	return maxf(shown.size.x / WIDTH_SHARE, shown.size.y / HEIGHT_SHARE)


## Where the camera stands and how it is turned to show [param box]: from the editor's
## angle, the box in the middle of the picture's width and standing near its bottom.
static func view_from(box: AABB) -> Transform3D:
	var basis: Basis = view_basis()
	var shown: Rect2 = seen(box)
	var across: float = shown.get_center().x
	var up: float = shown.position.y + view_size(box) * (0.5 - BOTTOM_SHARE)
	var back: float = -INF
	for index: int in 8:
		back = maxf(back, box.get_endpoint(index).dot(basis.z))
	return Transform3D(
		basis, basis.x * across + basis.y * up + basis.z * (back + _VIEW_DEPTH * 0.5)
	)


## How the camera is turned: as the editor's view is when it opens.
static func view_basis() -> Basis:
	return Basis.from_euler(
		Vector3(
			deg_to_rad(-LevelEditorView.ELEVATION_DEGREES),
			deg_to_rad(LevelEditorView.START_YAW_DEGREES),
			0.0
		)
	)


## The rectangle [param box] takes as the camera sees it, in metres across and up.
static func seen(box: AABB) -> Rect2:
	var basis: Basis = view_basis()
	var shown := Rect2()
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index)
		var point := Vector2(corner.dot(basis.x), corner.dot(basis.y))
		shown = Rect2(point, Vector2.ZERO) if index == 0 else shown.expand(point)
	return shown


## Puts [param level] baked in front of the camera, in place of the tile before. Null
## empties the view.
func _stage(level: LevelData) -> void:
	if _course != null:
		_view.remove_child(_course)
		_course.queue_free()
		_course = null
	if level == null:
		return
	_course = LevelCourseBuilder.new(tileset).build(level)
	# A picture needs no flag and nothing for a ball to touch.
	if _course.cup != null:
		_course.cup.free()
	for body: Node in _course.find_children("*", "CollisionObject3D", true, false):
		body.free()
	_view.add_child(_course)
	var box: AABB = _course.playing_bounds
	# The slab under the tile is one step thick.
	box.position.y -= tileset.grid.height_step
	box.size.y += tileset.grid.height_step
	_camera.transform = view_from(box)
	_camera.size = view_size(box)
	# A picture is one frame: the camera must not glide here from the tile before.
	_camera.reset_physics_interpolation()


## Keeps what the view drew last frame as the picture it was asked for.
func _keep_drawn() -> void:
	var image: Image = _view.get_texture().get_image()
	var key: String = _drawing
	_drawing = ""
	if image == null or image.is_empty():
		return
	# The colours of the tile's edge spread into the clear pixels round it, so the edge
	# stays clean when the picture is shown small.
	image.fix_alpha_edges()
	image.generate_mipmaps()
	pictures[key] = ImageTexture.create_from_image(image)
	thumbnail_made.emit(_tile_of(key), _turns_of(key))


func _key(tile_id: StringName, turns: int) -> String:
	return "%s %d" % [tile_id, posmod(turns, GridSide.TURNS)]


func _tile_of(key: String) -> StringName:
	return StringName(key.get_slice(" ", 0))


func _turns_of(key: String) -> int:
	return int(key.get_slice(" ", 1))
