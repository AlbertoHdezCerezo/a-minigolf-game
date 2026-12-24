class_name LevelEditorTilePreview
extends SubViewport
## The picture of one tile, for the Tiles tool's picker. It is given a tile and draws it
## itself: a level of that one tile, baked as the game bakes a level, seen from the
## editor's angle in a small view of its own, with nothing behind it. So a tile looks in
## the picker as it will on the grid, in the colours of the biome. Its texture is the
## picture, and is only good while the preview lives. It draws one frame each time its
## tile, its turns or its grid change, and when it is told to because the colours did.
## ARC-21.

## The side of the picture, in pixels: enough for a cell of the picker on a dense screen.
const SIDE: int = 168
## How much of the picture's width a tile of one cell takes, how much of its height the
## tallest tile may take, and how far above the picture's bottom every tile stands.
const WIDTH_SHARE: float = 22.0 / 30.0
const HEIGHT_SHARE: float = 28.0 / 30.0
const BOTTOM_SHARE: float = 1.1 / 30.0
## How the camera looks at the tile: as the editor's view does when it opens.
const ELEVATION_DEGREES: float = 45.0
const YAW_DEGREES: float = 45.0

const _VIEW_DEPTH: float = 8.0

## The tile it shows, or null for none.
var tile: CourseTile:
	set(value):
		tile = value
		redraw()
## How many quarter turns the tile is turned.
var turns: int = 0:
	set(value):
		turns = value
		redraw()
## The sizes the tile is built with: the game's own, unless it is given others.
var grid: CourseGridData = CourseGridData.new():
	set(value):
		grid = value
		redraw()

var _camera: Camera3D = Camera3D.new()
var _course: Course


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _VIEW_DEPTH
	# Nothing behind the tile, whatever the project draws behind its scenes.
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_CLEAR_COLOR
	add_child(_camera)
	# The sun gives a floor its full colour and casts no shadow from straight above. The
	# tones of the sides are the biome's own, as on the grid.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees.x = -90.0
	add_child(sun)


func _ready() -> void:
	redraw()


## Bakes the tile again and draws one frame of it. Called by itself when its tile or its
## turns change; call it when the colours of the biome did.
func redraw() -> void:
	if not is_inside_tree():
		return
	if _course != null:
		remove_child(_course)
		_course.queue_free()
		_course = null
	if tile != null:
		_stage()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Returns a level of [param tile] alone, turned [param turns] quarter turns, with no walls
## on its edges and a thin slab of ground under it.
static func one_tile_level(tile: CourseTile, turns: int) -> LevelData:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(tile.id, turns))
	for cell: Vector2i in tile.cells_at(turns):
		level.set_ground(cell, false)
	return level


## Returns how much of the world the camera shows, as the height of its view, to hold
## [param box]: a tile of one cell takes the same share of every picture, and a box that
## would not fit is shown smaller.
static func view_size(box: AABB) -> float:
	var shown: Rect2 = seen(box)
	return maxf(shown.size.x / WIDTH_SHARE, shown.size.y / HEIGHT_SHARE)


## Returns where the camera stands and how it is turned to show [param box]: from the
## editor's angle, the box in the middle of the picture's width and standing near its bottom.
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


## Returns how the camera is turned.
static func view_basis() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(-ELEVATION_DEGREES), deg_to_rad(YAW_DEGREES), 0.0))


## Returns the rectangle [param box] takes as the camera sees it, in metres across and up.
static func seen(box: AABB) -> Rect2:
	var basis: Basis = view_basis()
	var shown := Rect2()
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index)
		var point := Vector2(corner.dot(basis.x), corner.dot(basis.y))
		shown = Rect2(point, Vector2.ZERO) if index == 0 else shown.expand(point)
	return shown


## Returns the course it shows, or null for none.
func get_course() -> Course:
	return _course


## Puts the tile, baked, in front of the camera.
func _stage() -> void:
	# The baker builds a level, which names its tiles: a library of this one tile.
	var library := CourseTileLibrary.new()
	library.grid = grid
	library.tiles = [tile]
	_course = TileCourseBaker.new(library).bake(one_tile_level(tile, turns))
	# A picture needs no flag and nothing for a ball to touch. The course is not in the
	# tree yet, so they can go at once.
	if _course.cup != null:
		_course.cup.free()
	for body: Node in _course.find_children("*", "CollisionObject3D", true, false):
		body.free()
	add_child(_course)
	var box: AABB = _course.playing_bounds
	# The slab under the tile is one step thick.
	box.position.y -= grid.height_step
	box.size.y += grid.height_step
	_camera.transform = view_from(box)
	_camera.size = view_size(box)
	# A picture is one frame: the camera must not glide here from the tile before.
	_camera.reset_physics_interpolation()
