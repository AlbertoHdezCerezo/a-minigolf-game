class_name LevelEditorView
extends Node3D
## The level being edited, as the game shows it: baked as the game bakes it, under the same
## sun, in its biome, seen by the game's camera, with the grid on the layer being edited, what
## is on the others greyed out, the number of its layer on every tile, and the cursor. It bakes
## again after a change, once a frame however many there are. The view frames a level when it
## opens and stays there while it is edited. EDIT-01, EDIT-02, EDIT-04, EDIT-05, ARC-24.

const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

## The layer the grid lies on, 0 being the lowest.
var active_layer: int = 0:
	set(value):
		active_layer = value
		_grid.layer = value
		_numbers.layer = value
		_focus_layer()
		_show_cursor()
## Which hints it gives of what layer a tile is on.
var hints := LevelEditorLayerHints.new():
	set(value):
		hints.changed.disconnect(_show_hints)
		hints = value
		hints.changed.connect(_show_hints)
		_show_hints()

var _hole: HoleData
var _build: HoleBuild
var _is_stale: bool = false
## What is under the pointer, once it has been over the level.
var _is_pointing: bool = false
var _pointed_cell: Vector2i
var _over: PlacedTile
var _next: HoleTile

@onready var _biome: Biome = %Biome
@onready var _camera_rig: CameraRig = %CameraRig
@onready var _environment: LevelEnvironment = $LevelEnvironment
@onready var _grid: LevelEditorGrid = %Grid
@onready var _numbers: LevelEditorLayerNumbers = %Numbers
@onready var _cursor: LevelEditorCursor = %Cursor


func _init() -> void:
	hints.changed.connect(_show_hints)


func _ready() -> void:
	_grid.grid = TILES.grid
	_cursor.grid = TILES.grid


## Shows [param hole] in place of the one before, and frames it. One with no tiles is framed
## by the area of the grid.
func open(hole: HoleData) -> void:
	_hole = hole
	_bake()
	var bounds: AABB = _build.playing_bounds
	_camera_rig.frame(bounds if bounds.has_surface() else _grid_bounds())


## Shows the level again after it changed.
func refresh() -> void:
	if not _is_stale:
		_is_stale = true
		_bake.call_deferred()


## Shows [param biome] as the place around the level.
func show_biome(biome: BiomeConfig) -> void:
	_biome.apply(biome)


## Returns the cell of the layer being edited at [param at], in the pixels of the viewport.
func cell_at(at: Vector2) -> Vector2i:
	return _grid.cell_at_screen(get_viewport().get_camera_3d(), at)


## Shows [param cell] of the layer being edited as the one under the pointer, until it is
## told again: [param over], the tile that stands there, or where that is null [param next],
## the one a press would place. With neither, only the place shows.
func point_at(cell: Vector2i, over: PlacedTile, next: HoleTile) -> void:
	_is_pointing = true
	_pointed_cell = cell
	_over = over
	_next = next
	_show_cursor()


## Returns the level as it shows.
func get_build() -> HoleBuild:
	return _build


func _bake() -> void:
	_is_stale = false
	if _build != null:
		# It goes at the end of the frame, before it is drawn, and stays in the tree until then:
		# its water follows the size of the window.
		_build.queue_free()
	_build = TileHoleBuilder.new(TILES).bake(_hole)
	add_child(_build)
	_environment.sun_shadow.show_hole(_build)
	_number_tiles()
	_focus_layer()
	_show_cursor()


func _focus_layer() -> void:
	if _build != null:
		_build.focus_layer(active_layer if hints.is_active_layer_highlighted else -1)


## Numbers under the cursor are hidden: it is over them.
func _show_cursor() -> void:
	if not _is_pointing or _build == null:
		return
	if _over != null:
		_cursor.show_over(_over)
	else:
		var tile: CourseTile = TILES.find(_next.tile) if _next != null else CourseTile.new()
		var placed: HoleTile = _next if _next != null else HoleTile.new(tile.id)
		var new := PlacedTile.new(tile, placed, _pointed_cell, active_layer, TILES.grid)
		var below: Array[PlacedTile] = []
		for cell: Vector2i in new.cells:
			below.append(_highest_under(cell))
		_cursor.show_new(new, below, _next != null)
	var view: Basis = get_viewport().get_camera_3d().global_basis
	_numbers.leave_clear(_cursor.outline_in(view))


## The highest tile that shows over [param cell] under the layer being edited, or null.
func _highest_under(cell: Vector2i) -> PlacedTile:
	var highest: PlacedTile = null
	for tile: PlacedTile in _build.tiles:
		if tile.layer < active_layer and cell in tile.cells:
			if highest == null or tile.layer > highest.layer:
				highest = tile
	return highest


## Nothing is worked out for numbers that do not show.
func _number_tiles() -> void:
	_numbers.visible = hints.are_layers_numbered
	if _numbers.visible and _build != null:
		_numbers.show_build(_build, get_viewport().get_camera_3d(), TILES.grid)


func _show_hints() -> void:
	_grid.is_glass_shown = hints.are_layers_below_set_apart
	_cursor.is_height_shown = hints.is_placement_height_shown
	_number_tiles()
	_focus_layer()
	_show_cursor()


func _grid_bounds() -> AABB:
	var tile_size: float = TILES.grid.tile_size
	var area: Rect2 = Rect2(_grid.area)
	return AABB(
		Vector3(area.position.x, 0.0, area.position.y) * tile_size,
		Vector3(area.size.x, 0.0, area.size.y) * tile_size
	)
