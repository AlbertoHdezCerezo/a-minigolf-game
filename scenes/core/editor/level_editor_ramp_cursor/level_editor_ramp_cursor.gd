class_name LevelEditorRampCursor
extends Node3D
## What the level editor shows under the pointer with the ramp tool: the tile a ramp can join,
## its free sides as lines, the one a click picks the thickest, and the start of the ramp out
## of it. Where a click would do nothing it turns to the colour of danger, in dashes, and says
## why. The side the ramp starts from stays marked. Walls and blocks in front hide the marks,
## not the words. It reads no input: it is told what to show. EDIT-09.

const _COLOR: StringName = &"color"
const _DASHES: StringName = &"dashes"
const _SIZE: StringName = &"size"
## Why a click would do nothing, in words.
const _PROBLEMS: Dictionary[LevelEditorRampTool.Problem, StringName] = {
	LevelEditorRampTool.Problem.NO_TILE: &"editor.ramp.no_tile",
	LevelEditorRampTool.Problem.NO_FREE_SIDE: &"editor.ramp.no_free_side",
	LevelEditorRampTool.Problem.SAME_LAYER: &"editor.ramp.same_layer",
	LevelEditorRampTool.Problem.TOO_FAR: &"editor.ramp.too_far",
}

## The colours: the ink, its inverse for the words, and the one of danger.
@export var scheme: UiColourSchemeConfig
@export_group("Sides")
## How wide the line of the side a click picks is.
@export_range(0.005, 0.05, 0.001, "suffix:m") var near_width: float = 0.022
## How wide the lines of the other free sides are.
@export_range(0.005, 0.05, 0.001, "suffix:m") var free_width: float = 0.011
@export_range(0.0, 1.0, 0.05) var free_opacity: float = 0.55
@export_group("Problem")
## How many dashes a side of the mark has where a click would do nothing.
@export_range(1.0, 12.0, 1.0) var dashes: float = 5.0
## How far over its tiles the reason is, in tiles.
@export_range(0.0, 2.0, 0.05) var words_rise: float = 0.8
## How much taller than its words the label is, and how much wider, in heights of the label.
@export_range(1.0, 3.0, 0.05) var label_height: float = 1.8
@export_range(0.0, 2.0, 0.05) var label_margin: float = 0.8
@export_group("Start of the ramp")
## How far out of its side it goes, in tiles, and how far up or down, in steps.
@export_range(0.1, 2.0, 0.05) var stub_length: float = 0.75
@export_range(0.0, 4.0, 0.1) var stub_climb: float = 1.3

## The sizes of the grid. To be given before it shows anything.
var grid: CourseGridData

@onready var _tiles: MeshInstance3D = %Tiles
@onready var _tiles_material: ShaderMaterial = _tiles.material_override as ShaderMaterial
@onready var _near: MeshInstance3D = %Near
@onready var _near_material: ShaderMaterial = _near.material_override as ShaderMaterial
@onready var _free: Node3D = %Free
@onready var _stub: MeshInstance3D = %Stub
@onready var _start: Node3D = %Start
@onready var _start_tiles: MeshInstance3D = %StartTiles
@onready var _start_side: MeshInstance3D = %StartSide
@onready var _label: Node3D = %Label
@onready var _disc: MeshInstance3D = %Disc
@onready var _words: Label3D = %Words


func _ready() -> void:
	_color(_start_tiles, scheme.ink)
	_color(_start_side, scheme.ink)
	_color(_free.get_child(0) as MeshInstance3D, Color(scheme.ink, free_opacity))
	_words.modulate = scheme.ink_inverse


## Shows what a click with [param tool] would do.
func show_tool(tool: LevelEditorRampTool) -> void:
	_start.visible = tool.start != null
	if tool.start != null:
		_lay_cells(_start_tiles, tool.start.cells, tool.start.layer)
		_lay_side(_start_side, tool.start, near_width)
	var marked: Rect2i = tool.get_marked()
	var problem: LevelEditorRampTool.Problem = tool.get_problem()
	var is_problem: bool = problem != LevelEditorRampTool.Problem.NONE
	_tiles.visible = marked.has_area()
	_label.visible = is_problem
	if _tiles.visible:
		_lay_cells(_tiles, marked, tool.tab.active_layer, tool.get_tile())
	var color: Color = scheme.danger if is_problem else scheme.ink
	_color(_tiles, color)
	_color(_near, color)
	_tiles_material.set_shader_parameter(_DASHES, dashes if is_problem else 0.0)
	_show_sides(tool)
	if is_problem:
		_say(tr(_PROBLEMS[problem]), marked, tool.tab.active_layer)


## Returns what it covers where it says why a click would do nothing, as [param view], the basis
## of the camera, sees it: a convex outline in the camera's own plane, in metres. Empty when a
## click would pick something: the numbers of the tiles stay then.
func outline_in(view: Basis) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not _label.visible:
		return points
	for corner: Vector3 in LevelEditorCursor.corners_of(_tiles):
		points.append(Vector2(corner.dot(view.x), corner.dot(view.y)))
	var label := Vector2(_label.position.dot(view.x), _label.position.dot(view.y))
	var half: Vector2 = _label_size() * 0.5
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		points.append(label + half * corner)
	return HolePiece.outline_round(points)


func _show_sides(tool: LevelEditorRampTool) -> void:
	_near.visible = tool.near_side != 0
	# The whole ramp shows once it has both ends.
	_stub.visible = _near.visible and tool.start == null
	for index: int in GridSide.SIDES.size():
		var side: int = GridSide.SIDES[index]
		var line: MeshInstance3D = _free.get_child(index)
		line.visible = tool.free_sides & side != 0 and side != tool.near_side
		if line.visible:
			_lay_side(line, HoleRampEnd.new(tool.tab.active_layer, tool.tiles, side), free_width)
	if _near.visible:
		var end := HoleRampEnd.new(tool.tab.active_layer, tool.tiles, tool.near_side)
		_lay_side(_near, end, near_width)
		_lean_stub(end)


func _lay_cells(mark: MeshInstance3D, cells: Rect2i, layer: int, tile: PlacedTile = null) -> void:
	var ground: Rect2 = LevelEditorCursor.ground_of(cells, grid.tile_size)
	LevelEditorCursor.lay(mark, ground, tile, layer * grid.height_step)


func _lay_side(line: MeshInstance3D, end: HoleRampEnd, width: float) -> void:
	var half: Vector2 = end.outward().orthogonal().abs() * end.length() * 0.5 * grid.tile_size
	var middle: Vector2 = end.middle() * grid.tile_size
	var ground: Rect2 = Rect2(middle - half, half * 2.0).grow(width * 0.5)
	LevelEditorCursor.lay(line, ground, null, end.layer * grid.height_step)


## Leans it from [param end]: down to the layers below, or up from the lowest.
func _lean_stub(end: HoleRampEnd) -> void:
	var out: Vector2 = end.outward() * stub_length * grid.tile_size
	var climb: float = stub_climb * grid.height_step * (1.0 if end.layer == 0 else -1.0)
	var along: Vector2 = end.outward().orthogonal() * end.length() * grid.tile_size
	var middle: Vector2 = end.middle() * grid.tile_size + out * 0.5
	_stub.transform = Transform3D(
		Basis(Vector3(along.x, 0.0, along.y), Vector3.UP, Vector3(out.x, climb, out.y)),
		Vector3(middle.x, end.layer * grid.height_step + climb * 0.5, middle.y)
	)
	_stub.reset_physics_interpolation()


func _say(reason: String, cells: Rect2i, layer: int) -> void:
	_words.text = reason
	var middle: Vector2 = LevelEditorCursor.ground_of(cells, grid.tile_size).get_center()
	var height: float = layer * grid.height_step + words_rise * grid.tile_size
	_label.position = Vector3(middle.x, height, middle.y)
	_label.reset_physics_interpolation()
	_disc.set_instance_shader_parameter(_COLOR, scheme.ink)
	_disc.set_instance_shader_parameter(_SIZE, _label_size())


func _label_size() -> Vector2:
	var words: Vector2 = _words.font.get_string_size(
		_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _words.font_size
	)
	var height: float = _words.font_size * _words.pixel_size * label_height
	return Vector2(words.x * _words.pixel_size + height * label_margin, height)


func _color(mark: MeshInstance3D, color: Color) -> void:
	(mark.material_override as ShaderMaterial).set_shader_parameter(_COLOR, color)
