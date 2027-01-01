class_name LevelEditorGrid
extends Node3D
## The grid the level editor draws on the layer being edited, so a person sees where tiles
## go: the lines between cells, a frame round the area, a mark on one cell, and a pane of glass
## over what is below the layer. It also says which cell a point is over. Cells are counted
## from the node's place: a cell's middle is a whole number of tiles from it. It reads no
## input: it is given what to show. Hide it as any node. TILE-01, TILE-02, EDIT-02, EDIT-04,
## EDIT-05, ARC-23.

const _TILE_SIZE: StringName = &"tile_size"
const _AREA_CENTER: StringName = &"area_center"
const _AREA_SIZE: StringName = &"area_size"
const _FADE_DISTANCE: StringName = &"fade_distance"
const _EDGE_FADE: StringName = &"edge_fade"
const _LINE_COLOR: StringName = &"line_color"
const _LINE_WIDTH: StringName = &"line_width"
const _FRAME_COLOR: StringName = &"frame_color"
const _FRAME_WIDTH: StringName = &"frame_width"
const _OUTLINE_COLOR: StringName = &"outline_color"
const _OUTLINE_WIDTH: StringName = &"outline_width"
const _FILL_OPACITY: StringName = &"fill_opacity"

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
## Whether the pane of glass lies under the layer.
@export var is_glass_shown: bool = true:
	set(value):
		is_glass_shown = value
		_refresh()

var _highlighted_cell: Vector2i
var _is_highlighting: bool = false
var _is_highlight_taken: bool = false
var _highlight_height: float = 0.0

@onready var _plane: MeshInstance3D = %Plane
@onready var _material: ShaderMaterial = _plane.material_override as ShaderMaterial
@onready var _glass: MeshInstance3D = %Glass
@onready var _glass_material: StandardMaterial3D = _glass.material_override as StandardMaterial3D
@onready var _highlight: MeshInstance3D = %Highlight
@onready var _highlight_material: ShaderMaterial = _highlight.material_override as ShaderMaterial


func _ready() -> void:
	_refresh()


## Marks [param cell] of the layer, in place of the cell marked before. A cell that
## [param is_taken] is marked in another colour, and [param height] above the layer: on top
## of what stands there, so the mark is not hidden under it. Both are told for the layer of
## the moment: mark the cell again when the layer changes.
func highlight(cell: Vector2i, is_taken: bool = false, height: float = 0.0) -> void:
	_highlighted_cell = cell
	_is_highlighting = true
	_is_highlight_taken = is_taken
	_highlight_height = height
	_refresh_highlight()


## Leaves no cell marked.
func clear_highlight() -> void:
	_is_highlighting = false
	_refresh_highlight()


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
	_refresh_highlight()
	_plane.visible = config != null and grid != null
	_glass.visible = _plane.visible and is_glass_shown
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


func _refresh_highlight() -> void:
	if not is_node_ready():
		return
	_highlight.visible = _is_highlighting and config != null and grid != null
	if not _highlight.visible:
		return
	var place: Vector2 = Vector2(_highlighted_cell) * grid.tile_size
	var height: float = _layer_height() + _highlight_height + config.lift
	_highlight.position = Vector3(place.x, height, place.y)
	_highlight.scale = Vector3(grid.tile_size, 1.0, grid.tile_size)
	_highlight.reset_physics_interpolation()  # it jumps to its new cell, it does not slide
	var color: Color = (
		config.highlight_taken_color if _is_highlight_taken else config.highlight_color
	)
	_highlight_material.set_shader_parameter(_OUTLINE_COLOR, Color(color, config.highlight_opacity))
	_highlight_material.set_shader_parameter(_OUTLINE_WIDTH, config.highlight_width)
	_highlight_material.set_shader_parameter(_FILL_OPACITY, config.highlight_fill_opacity)
