class_name LevelEditorGrid
extends Node3D
## The grid the level editor draws on the layer being edited, so a person sees where tiles
## go, and the maths that says which cell a point is over. Cells are counted from the
## node's place: a cell's middle is a whole number of tiles from it. It reads no input: it
## is given what to show. Hide it as any node. TILE-01, TILE-02, EDIT-02, EDIT-04, ARC-23.

const _TILE_SIZE: StringName = &"tile_size"
const _AREA_CENTER: StringName = &"area_center"
const _AREA_SIZE: StringName = &"area_size"
const _FADE_DISTANCE: StringName = &"fade_distance"
const _LINE_COLOR: StringName = &"line_color"
const _LINE_WIDTH: StringName = &"line_width"
const _HIGHLIGHT_COLOR: StringName = &"highlight_color"
const _HIGHLIGHT_CENTER: StringName = &"highlight_center"
const _IS_HIGHLIGHTING: StringName = &"is_highlighting"

## The look of the grid. Nothing is drawn without it.
@export var config: LevelEditorGridConfig:
	set = _set_config
## The sizes of the grid. Nothing is drawn, and no cell is found, without it.
@export var grid: CourseGridData:
	set(value):
		grid = value
		_refresh()
## The layer the grid lies on.
@export var layer: int = 0:
	set(value):
		layer = value
		_refresh()
## The cells the grid covers at full strength. It fades out past them.
@export var area: Rect2i = Rect2i(-8, -8, 16, 16):
	set(value):
		area = value
		_refresh()

var _highlighted_cell: Vector2i
var _is_highlighting: bool = false

@onready var _plane: MeshInstance3D = %Plane
@onready var _material: ShaderMaterial = _plane.material_override as ShaderMaterial


func _ready() -> void:
	_refresh()


## Fills [param cell] of the layer, in place of the cell filled before.
func highlight(cell: Vector2i) -> void:
	_highlighted_cell = cell
	_is_highlighting = true
	_refresh()


## Leaves no cell filled.
func clear_highlight() -> void:
	_is_highlighting = false
	_refresh()


## Returns the cell [param point], a point in the world, is over or under. A point on the
## border of two cells is over the one further along the grid.
func cell_at_point(point: Vector3) -> Vector2i:
	if grid == null:
		push_error("LevelEditorGrid has no grid to count cells on.")
		return Vector2i.ZERO
	var place: Vector3 = to_local(point)
	return Vector2i((Vector2(place.x, place.z) / grid.tile_size + Vector2.ONE * 0.5).floor())


## Returns the cell of the layer that shows at [param screen_position], in the pixels of
## [param camera]'s viewport. The camera must not be physics interpolated (ScreenProjection).
func cell_at_screen(camera: Camera3D, screen_position: Vector2) -> Vector2i:
	if grid == null:
		push_error("LevelEditorGrid has no grid to count cells on.")
		return Vector2i.ZERO
	var height: float = to_global(Vector3.UP * _layer_height()).y
	return cell_at_point(ScreenProjection.screen_to_world(camera, screen_position, height))


func _layer_height() -> float:
	return layer * grid.height_step


func _set_config(value: LevelEditorGridConfig) -> void:
	if config != null:
		config.changed.disconnect(_refresh)
	config = value
	if config != null:
		config.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_plane.visible = config != null and grid != null
	if not _plane.visible:
		return
	var area_size: Vector2 = Vector2(area.size) * grid.tile_size
	# A cell's middle is on a whole tile, so the area starts half a tile before its first.
	var area_center: Vector2 = (Vector2(area.position) - Vector2.ONE * 0.5) * grid.tile_size
	area_center += area_size * 0.5
	var reach: Vector2 = area_size + Vector2.ONE * 2.0 * config.fade_distance
	_plane.position = Vector3(area_center.x, _layer_height() + config.lift, area_center.y)
	_plane.scale = Vector3(reach.x, 1.0, reach.y)
	_plane.reset_physics_interpolation()  # it jumps to its new place, it does not slide
	_material.set_shader_parameter(_TILE_SIZE, grid.tile_size)
	_material.set_shader_parameter(_AREA_CENTER, area_center)
	_material.set_shader_parameter(_AREA_SIZE, area_size)
	_material.set_shader_parameter(_FADE_DISTANCE, config.fade_distance)
	_material.set_shader_parameter(_LINE_COLOR, Color(config.line_color, config.line_opacity))
	_material.set_shader_parameter(_LINE_WIDTH, config.line_width)
	_material.set_shader_parameter(
		_HIGHLIGHT_COLOR, Color(config.highlight_color, config.highlight_opacity)
	)
	_material.set_shader_parameter(_HIGHLIGHT_CENTER, Vector2(_highlighted_cell) * grid.tile_size)
	_material.set_shader_parameter(_IS_HIGHLIGHTING, _is_highlighting)
