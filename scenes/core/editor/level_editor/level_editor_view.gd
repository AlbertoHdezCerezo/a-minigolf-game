class_name LevelEditorView
extends Node3D
## The level being edited, as the game shows it: baked as the game bakes it, under the same
## sun, in its biome, seen by the game's camera, with the grid on the layer being edited, what
## is on the others greyed out, and the number of its layer on every tile. It bakes again after
## a change, once a frame however many there are. The view frames a level when it opens and
## stays there while it is edited. EDIT-01, EDIT-02, EDIT-05, ARC-24.

const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

## The layer the grid lies on, 0 being the lowest.
var active_layer: int = 0:
	set(value):
		active_layer = value
		_grid.layer = value
		_numbers.layer = value
		_focus_layer()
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

@onready var _biome: Biome = %Biome
@onready var _camera_rig: CameraRig = %CameraRig
@onready var _environment: LevelEnvironment = $LevelEnvironment
@onready var _grid: LevelEditorGrid = %Grid
@onready var _numbers: LevelEditorLayerNumbers = %Numbers


func _init() -> void:
	hints.changed.connect(_show_hints)


func _ready() -> void:
	_grid.grid = TILES.grid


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


## Marks [param cell] as the one under the pointer. [param tile] is the one that stands there,
## or null: the mark lies on top of it, in another colour.
func mark(cell: Vector2i, tile: CourseTile) -> void:
	var height: float = tile.rise * TILES.grid.height_step if tile != null else 0.0
	_grid.highlight(cell, tile != null, height)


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


func _focus_layer() -> void:
	if _build != null:
		_build.focus_layer(active_layer if hints.is_active_layer_highlighted else -1)


## Nothing is worked out for numbers that do not show.
func _number_tiles() -> void:
	_numbers.visible = hints.are_layers_numbered
	if _numbers.visible and _build != null:
		_numbers.show_build(_build, get_viewport().get_camera_3d(), TILES.grid)


func _show_hints() -> void:
	_grid.is_glass_shown = hints.are_layers_below_set_apart
	_number_tiles()
	_focus_layer()


func _grid_bounds() -> AABB:
	var tile_size: float = TILES.grid.tile_size
	var area: Rect2 = Rect2(_grid.area)
	return AABB(
		Vector3(area.position.x, 0.0, area.position.y) * tile_size,
		Vector3(area.size.x, 0.0, area.size.y) * tile_size
	)
