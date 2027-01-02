class_name LevelEditorGrid
extends Node3D
## The grid the level editor draws on the layer being edited, so a person sees where tiles
## go: the lines between cells, a frame round the area, and a pane of glass over what is below
## the layer. It also says which cell a point is over. Cells are counted from the node's place:
## a cell's middle is a whole number of tiles from it. It reads no input: it is given what to
## show. Hide it as any node. TILE-01, TILE-02, EDIT-02, EDIT-05, ARC-23.

const _TILE_SIZE: StringName = &"tile_size"
const _AREA_CENTER: StringName = &"area_center"
const _AREA_SIZE: StringName = &"area_size"
const _FADE_DISTANCE: StringName = &"fade_distance"
const _EDGE_FADE: StringName = &"edge_fade"
const _LINE_COLOR: StringName = &"line_color"
const _LINE_WIDTH: StringName = &"line_width"
const _FRAME_COLOR: StringName = &"frame_color"
const _FRAME_WIDTH: StringName = &"frame_width"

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
## Whether the lines and the frame show.
@export var are_lines_shown: bool = true:
	set(value):
		are_lines_shown = value
		_refresh()
## Whether the pane of glass lies under the layer.
@export var is_glass_shown: bool = true:
	set(value):
		is_glass_shown = value
		_refresh()

@onready var _plane: MeshInstance3D = %Plane
@onready var _material: ShaderMaterial = _plane.material_override as ShaderMaterial
@onready var _glass: MeshInstance3D = %Glass
@onready var _glass_material: StandardMaterial3D = _glass.material_override as StandardMaterial3D


func _ready() -> void:
	_refresh()


## Returns the cell that holds [param place], in tiles, a cell's middle being at its
## coordinates.
static func cell_of(place: Vector2) -> Vector2i:
	return Vector2i((place + Vector2.ONE * 0.5).floor())


## Returns the cell [param point], a point in the world, is over or under. A point on the
## border of two cells is over the one further along the grid.
func cell_at_point(point: Vector3) -> Vector2i:
	return cell_of(_in_tiles(point))


## Returns the cell of the layer that shows at [param screen_position], in the pixels of
## [param camera]'s viewport. The camera must not be physics interpolated (ScreenProjection).
func cell_at_screen(camera: Camera3D, screen_position: Vector2) -> Vector2i:
	return cell_of(place_at_screen(camera, screen_position))


## Returns the place on the layer that shows at [param screen_position], as
## [method cell_at_screen] does for cells: in tiles, a cell's middle being at its coordinates.
func place_at_screen(camera: Camera3D, screen_position: Vector2) -> Vector2:
	var height: float = to_global(Vector3.UP * _layer_height()).y
	return _in_tiles(ScreenProjection.screen_to_world(camera, screen_position, height))


func _in_tiles(point: Vector3) -> Vector2:
	if grid == null:
		push_error("LevelEditorGrid has no grid to count cells on.")
		return Vector2.ZERO
	var place: Vector3 = to_local(point)
	return Vector2(place.x, place.z) / grid.tile_size


func _layer_height() -> float:
	return layer * grid.height_step if grid != null else 0.0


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
	var is_ready_to_draw: bool = config != null and grid != null
	_plane.visible = is_ready_to_draw and are_lines_shown
	_glass.visible = is_ready_to_draw and is_glass_shown
	if not is_ready_to_draw:
		return
	var area_size: Vector2 = Vector2(area.size) * grid.tile_size
	# A cell's middle is on a whole tile, so the area starts half a tile before its first.
	var area_center: Vector2 = (Vector2(area.position) - Vector2.ONE * 0.5) * grid.tile_size
	area_center += area_size * 0.5
	var reach: Vector2 = area_size + Vector2.ONE * 2.0 * config.fade_distance
	_plane.position = Vector3(area_center.x, _layer_height() + config.lift, area_center.y)
	_plane.scale = Vector3(reach.x, 1.0, reach.y)
	_plane.reset_physics_interpolation()  # it jumps to its new place, it does not slide
	# Under the water of the layer, so all that is on the layer shows clear.
	var glass_height: float = _layer_height() - grid.water_depth - config.lift
	_glass.position = Vector3(area_center.x, glass_height, area_center.y)
	_glass.scale = Vector3(area_size.x, 1.0, area_size.y)
	_glass.reset_physics_interpolation()
	_glass_material.albedo_color = Color(config.glass_color, config.glass_opacity)
	_material.set_shader_parameter(_TILE_SIZE, grid.tile_size)
	_material.set_shader_parameter(_AREA_CENTER, area_center)
	_material.set_shader_parameter(_AREA_SIZE, area_size)
	_material.set_shader_parameter(_FADE_DISTANCE, config.fade_distance)
	_material.set_shader_parameter(_EDGE_FADE, config.edge_fade)
	_material.set_shader_parameter(_LINE_COLOR, Color(config.line_color, config.line_opacity))
	_material.set_shader_parameter(_LINE_WIDTH, config.line_width)
	_material.set_shader_parameter(_FRAME_COLOR, Color(config.line_color, config.frame_opacity))
	_material.set_shader_parameter(_FRAME_WIDTH, config.frame_width)
