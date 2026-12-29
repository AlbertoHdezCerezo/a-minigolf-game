class_name LevelEditorTilePreview
extends SubViewport
## The picture of one tile, for the draw tile tool. It is given a tile and draws it
## itself: a level of that one tile, baked as the game bakes a level, seen from the
## editor's angle in a small view of its own, with nothing behind it. So a tile looks in
## the picker as it will on the grid, in the colours of the biome. Its texture is the
## picture, and is only good while the preview lives. It draws one frame each time its
## tile, its turn or its grid changes. ARC-21, TILE-07.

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
## How many quarter turns the tile is shown turned, as it would be placed.
var quarter_turns: int = 0:
	set(value):
		quarter_turns = value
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
	# A picture is one frame: what is in it is where it is put at once, not glided to from
	# where it was for the tile before.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _VIEW_DEPTH
	# Nothing behind the tile, whatever the project draws behind its scenes.
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_CLEAR_COLOR
	add_child(_camera)
	# The sun gives a floor its full colour, and from straight above no shadow of it shows.
	# It has to cast them all the same: without, a floor in a level that has a sun is drawn
	# as if in the shade. The tones of the sides are the biome's own, as on the grid.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees.x = -90.0
	sun.shadow_enabled = true
	add_child(sun)


func _ready() -> void:
	redraw()


## Returns the course it shows, or null for none.
func get_course() -> Course:
	return _course


## Bakes the tile again and draws one frame of it. To be asked for when the biome changes:
## its colours are those of the moment the picture is drawn.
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


## Puts the tile, baked, in front of the camera.
func _stage() -> void:
	# The baker builds a level, which names its tiles: a library of this one tile, and a
	# level of it alone with no ground under it but a thin slab.
	var library := CourseTileLibrary.new()
	library.grid = grid
	library.tiles = [tile]
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(tile.id, quarter_turns))
	for cell: Vector2i in tile.cells_at(quarter_turns):
		level.set_ground(cell, false)
	_course = TileCourseBaker.new(library).bake(level)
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
	_frame(box)
	for water: Water in _course.waters:
		water.draw_once()


## Points the camera at [param box] from the editor's angle: a tile of one cell takes the
## same share of every picture, a box that would not fit is shown smaller, and every box
## is in the middle of the picture's width and stands near its bottom.
func _frame(box: AABB) -> void:
	var basis := Basis.from_euler(
		Vector3(deg_to_rad(-ELEVATION_DEGREES), deg_to_rad(YAW_DEGREES), 0.0)
	)
	# The rectangle the box takes as the camera sees it, and how near it comes.
	var shown := Rect2()
	var back: float = -INF
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index)
		var point := Vector2(corner.dot(basis.x), corner.dot(basis.y))
		shown = Rect2(point, Vector2.ZERO) if index == 0 else shown.expand(point)
		back = maxf(back, corner.dot(basis.z))
	_camera.size = maxf(shown.size.x / WIDTH_SHARE, shown.size.y / HEIGHT_SHARE)
	var up: float = shown.position.y + _camera.size * (0.5 - BOTTOM_SHARE)
	_camera.transform = Transform3D(
		basis, basis.x * shown.get_center().x + basis.y * up + basis.z * (back + _VIEW_DEPTH * 0.5)
	)
