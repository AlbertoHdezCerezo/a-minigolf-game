class_name LevelEditorCursor
extends Node3D
## What the level editor shows under the pointer. Over an empty place, the tile a press would
## put there, in its own colours and at its own height, with the number of its layer: dashed
## lines go down from its corners to a dark mark on what is below, or on the lowest layer. Over
## a tile of the layer, a mark on that tile alone. Walls and blocks in front hide it, as they
## would the tile. It reads no input: it is told what to show. EDIT-02, EDIT-04, EDIT-05.

const _COLOR: StringName = &"color"
## How far above a floor its marks lie, in metres, so the floor does not hide them.
const _LIFT: float = 0.002
## Where the number goes on a tee or a cup, from the middle of the tile, in tiles: to its left
## on the screen, out of the way of the ring and the hole.
const _BESIDE: Vector3 = Vector3(-0.22, 0.0, 0.22)

## The colours of its marks and lines: the ink.
@export var scheme: UiColourSchemeConfig

## The sizes of the grid. To be given before it shows anything.
var grid: CourseGridData
## Whether it shows how high the tile is: the lines, the mark below and the number. It counts
## from the next time it shows something.
var is_height_shown: bool = true

## The model of the tile to be placed, or null before the first one, and what it was made of.
var _model: HoleBuild
var _model_tile: CourseTile
var _model_turns: int

@onready var _taken: MeshInstance3D = %Taken
@onready var _outline: MeshInstance3D = %Outline
@onready var _height: Node3D = %Height
@onready var _drops: Node3D = %Drops
@onready var _footprints: Node3D = %Footprints
@onready var _badge: LevelEditorLayerBadge = %Badge


## Returns the ground [param cells] take in the world, in metres.
static func ground_of(cells: Rect2i, tile_size: float) -> Rect2:
	var start: Vector2 = Vector2(cells.position) - Vector2.ONE * 0.5
	return Rect2(start * tile_size, Vector2(cells.size) * tile_size)


## Stretches [param mark], a flat mesh one unit wide, over [param ground], on top of
## [param tile] and leaning as it does: at [param height] where there is none.
static func lay(mark: Node3D, ground: Rect2, tile: PlacedTile, height: float = 0.0) -> void:
	var start: float = _top_of(tile, ground.position, height)
	var along: float = _top_of(tile, ground.position + Vector2(ground.size.x, 0.0), height) - start
	var across: float = _top_of(tile, ground.position + Vector2(0.0, ground.size.y), height) - start
	var middle: Vector2 = ground.get_center()
	mark.transform = Transform3D(
		Basis(Vector3(ground.size.x, along, 0.0), Vector3.UP, Vector3(0.0, across, ground.size.y)),
		Vector3(middle.x, start + (along + across) * 0.5 + _LIFT, middle.y)
	)
	mark.reset_physics_interpolation()  # it jumps to its new place, it does not slide


## Returns the corners of [param mark], as [method lay] left it.
static func corners_of(mark: Node3D) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for index: int in 4:
		corners.append(mark.transform * Vector3((index & 1) - 0.5, 0.0, (index >> 1) - 0.5))
	return corners


static func _top_of(tile: PlacedTile, place: Vector2, height: float) -> float:
	return tile.top_at(place) if tile != null else height


func _ready() -> void:
	for mark: MeshInstance3D in [_taken, _outline, _footprints.get_child(0), _drops.get_child(0)]:
		(mark.material_override as ShaderMaterial).set_shader_parameter(_COLOR, scheme.ink)


## Marks [param tile], one that stands on the layer.
func show_over(tile: PlacedTile) -> void:
	_show_parts(true)
	lay(_taken, _ground_of(tile.cells), tile)


## Shows [param tile], one that is not there, over [param below]: the highest tile under each
## of its cells, or null where there is none. Its model shows when it [param is_placing] it:
## without, only its place does.
func show_new(tile: PlacedTile, below: Array[PlacedTile], is_placing: bool) -> void:
	_show_parts(false)
	lay(_outline, _ground_of(tile.cells), tile)
	if is_placing:
		_show_model(tile)
	if _model != null:
		_model.visible = is_placing
	_badge.position = _outline.position
	if tile.tile.marker != CourseTile.Marker.NONE:
		_badge.position += _BESIDE * grid.tile_size
	_badge.reset_physics_interpolation()
	_badge.show_layer(tile.layer)
	_badge.set_active(true)
	var has_way_down: bool = tile.layer > 0
	_drops.visible = has_way_down
	_footprints.visible = has_way_down
	if has_way_down:
		_lay_footprints(tile, below)
		_drop_lines(tile, below, is_placing)


## Returns what it covers, as [param view], the basis of the camera, sees it: a convex outline
## in the camera's own plane, in metres. Empty when it marks a tile that is there.
func outline_in(view: Basis) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not _outline.visible:
		return points
	var corners: PackedVector3Array = corners_of(_outline)
	for corner: Vector3 in corners_of(_outline):
		corners.append(corner + Vector3.DOWN * grid.height_step)
	if _footprints.is_visible_in_tree():
		for footprint: MeshInstance3D in _footprints.get_children():
			if footprint.visible:
				corners.append_array(corners_of(footprint))
	for corner: Vector3 in corners:
		points.append(Vector2(corner.dot(view.x), corner.dot(view.y)))
	return HolePiece.outline_round(points)


func _show_parts(is_over: bool) -> void:
	_taken.visible = is_over
	_outline.visible = not is_over
	_height.visible = not is_over and is_height_shown
	if _model != null:
		_model.visible = not is_over


## Puts the model of [param tile] where the tile would be. It is made again only for another
## tile, or one turned another way.
func _show_model(tile: PlacedTile) -> void:
	if _model == null or tile.tile != _model_tile or tile.turns != _model_turns:
		if _model != null:
			_model.queue_free()
		_model = LevelEditorTileModel.bake(tile.tile, tile.turns, grid)
		_model_tile = tile.tile
		_model_turns = tile.turns
		for mesh: GeometryInstance3D in _model.find_children(
			"*", "GeometryInstance3D", true, false
		):
			# It is not there yet: it leaves no shadow on the level.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_model)
	_model.position = Vector3(
		tile.cell.x * grid.tile_size, tile.layer * grid.height_step, tile.cell.y * grid.tile_size
	)
	_model.reset_physics_interpolation()


## Lays a mark on what is under each cell of [param tile].
func _lay_footprints(tile: PlacedTile, below: Array[PlacedTile]) -> void:
	while _footprints.get_child_count() < tile.cells.size():
		_footprints.add_child(_footprints.get_child(0).duplicate())
	for index: int in _footprints.get_child_count():
		var footprint: MeshInstance3D = _footprints.get_child(index)
		footprint.visible = index < tile.cells.size()
		if footprint.visible:
			lay(footprint, _ground_of([tile.cells[index]]), below[index])


## Draws a line down from each corner of [param tile] to what is there, from under its model
## when it [param is_placing] it.
func _drop_lines(tile: PlacedTile, below: Array[PlacedTile], is_placing: bool) -> void:
	var ground: Rect2 = _ground_of(tile.cells)
	var thickness: float = grid.height_step if is_placing else 0.0
	for index: int in _drops.get_child_count():
		var corner: Vector2 = ground.position + ground.size * Vector2(index & 1, index >> 1)
		var inside: Vector2 = corner.lerp(ground.get_center(), 0.1) / grid.tile_size
		var under: PlacedTile = below[tile.cells.find(Vector2i(inside.round()))]
		var from: float = tile.top_at(corner) - thickness
		var drop: MeshInstance3D = _drops.get_child(index)
		var length: float = from - _top_of(under, corner, 0.0)
		drop.visible = length > 0.0
		if drop.visible:
			drop.position = Vector3(corner.x, from, corner.y)
			drop.scale.y = length
			drop.reset_physics_interpolation()


## The ground [param cells] take in the world: they make a rectangle.
func _ground_of(cells: Array[Vector2i]) -> Rect2:
	var covered := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		covered = covered.merge(Rect2i(cell, Vector2i.ONE))
	return ground_of(covered, grid.tile_size)
