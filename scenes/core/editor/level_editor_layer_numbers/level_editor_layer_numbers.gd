class_name LevelEditorLayerNumbers
extends Node3D
## The number of its layer on every tile of the level being edited. A number is never cut in
## half: where a wall or a block in front would hide part of it, it moves to a place on its
## tile that shows whole, and a tile with no such place has none. They lie under the glass of
## the grid. A flexible ramp has no number: it joins two layers. EDIT-05.

const _BADGE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_layer_numbers/level_editor_layer_badge.tscn"
)
## How far from the middle of its tile a badge moves, in tiles: no further than it has to. Only
## the last is far enough to leave the middle of the tile clear.
const _STEPS: Array[float] = [0.048, 0.15, 0.22]
## The ways it can move, on the ground. To the sides of the screen first, for the editor looks
## along the diagonal of the cells. The last two go past a post in the middle.
const _WAYS: Array[Vector2] = [
	Vector2(-1.0, 1.0),
	Vector2(1.0, -1.0),
	Vector2(-1.0, -1.0),
	Vector2(1.0, 1.0),
	Vector2(0.0, -1.0),
	Vector2(-1.0, 0.0),
	Vector2(1.0, 0.0),
	Vector2(0.0, 1.0),
	Vector2(-1.0, 0.4),
	Vector2(0.4, -1.0),
]
## How many points of its edge are looked at to know whether a badge shows whole.
const _EDGE_POINTS: int = 12
## How far in front of its floor a point is looked at from, in metres, so the floor itself
## does not hide it.
const _CLEARANCE: float = 0.002

## The layer being edited: its numbers are dark.
var layer: int = 0:
	set(value):
		layer = value
		_show_active()

## The layer of each badge, in the order of the children.
var _layers := PackedInt32Array()
## What the cursor covers, in the plane of the camera.
var _covered := PackedVector2Array()
## The basis of the camera the numbers are placed for.
var _view: Basis
## What can hide a badge.
var _solids: Array[TriangleMesh] = []


## Numbers the tiles of [param build], as [param camera] sees them, in place of those before.
## [param grid] has the sizes they are built with.
func show_build(build: HoleBuild, camera: Camera3D, grid: CourseGridData) -> void:
	_solids = build.solids()
	_view = camera.global_basis
	_layers.clear()
	for tile: PlacedTile in build.tiles:
		if _layers.size() == get_child_count():
			add_child(_BADGE.instantiate())
		var badge: LevelEditorLayerBadge = get_child(_layers.size())
		var place: Vector3 = _place_on(tile, badge.size_for(tile.layer), _view, grid)
		if not place.is_finite():
			continue
		badge.position = place
		badge.reset_physics_interpolation()
		badge.show_layer(tile.layer)
		_layers.append(tile.layer)
	_solids.clear()
	_show_active()


## Hides the numbers that [param outline] covers, even in part: what the cursor takes in the
## plane of the camera. Only those of the layers under the one being edited, where the cursor
## is: it is never in front of the others.
func leave_clear(outline: PackedVector2Array) -> void:
	_covered = outline
	_show_active()


## Those left over from a larger level wait, hidden.
func _show_active() -> void:
	for index: int in get_child_count():
		var badge: LevelEditorLayerBadge = get_child(index)
		badge.visible = index < _layers.size() and not _is_covered(badge, _layers[index])
		if badge.visible:
			badge.set_active(_layers[index] == layer)


func _is_covered(badge: LevelEditorLayerBadge, on_layer: int) -> bool:
	if _covered.is_empty() or on_layer >= layer:
		return false
	var place := Vector2(badge.position.dot(_view.x), badge.position.dot(_view.y))
	if Geometry2D.is_point_in_polygon(place, _covered):
		return true
	for index: int in _covered.size():
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
			place, _covered[index], _covered[(index + 1) % _covered.size()]
		)
		if place.distance_to(nearest) < badge.size_for(on_layer).x * 0.5:
			return true
	return false


## The place on [param tile] for a badge of [param size], or an infinite one when it would show
## whole nowhere. The tee and the cup keep the middle of theirs.
func _place_on(tile: PlacedTile, size: Vector2, view: Basis, grid: CourseGridData) -> Vector3:
	var middle: Vector3 = tile.in_space(
		Vector2(tile.tile.size - Vector2i.ONE) * 0.5 * grid.tile_size
	)
	var moves: Array[Vector2] = []
	var has_marker: bool = tile.tile.marker != CourseTile.Marker.NONE
	if not has_marker:
		moves.append(Vector2.ZERO)
	for step: float in _STEPS.slice(-1) if has_marker else _STEPS:
		for way: Vector2 in _WAYS:
			moves.append(way * step * grid.tile_size)
	for move: Vector2 in moves:
		var at: Vector2 = Vector2(middle.x, middle.z) + move
		var place: Vector3 = _on_top(tile, at)
		var along: Vector3 = _on_top(tile, at + Vector2.RIGHT) - place
		var across: Vector3 = _on_top(tile, at + Vector2.DOWN) - place
		if _shows_whole(Plane(across.cross(along).normalized(), place), place, size, view):
			return place
	return Vector3.INF


func _on_top(tile: PlacedTile, at: Vector2) -> Vector3:
	return Vector3(at.x, tile.top_at(at), at.y)


## Whether nothing stands in front of a badge of [param size] at [param place] on [param top].
func _shows_whole(top: Plane, place: Vector3, size: Vector2, view: Basis) -> bool:
	var radius: float = size.y * 0.5
	var points := PackedVector3Array([place])
	for index: int in _EDGE_POINTS:
		var edge: Vector2 = Vector2.from_angle(TAU * index / _EDGE_POINTS) * radius
		edge.x += signf(edge.x) * (size.x * 0.5 - radius)
		var point: Vector3 = place + view.x * edge.x + view.y * edge.y
		# The point of the tile the camera sees there.
		points.append(point - view.z * top.distance_to(point) / top.normal.dot(view.z))
	for point: Vector3 in points:
		for solid: TriangleMesh in _solids:
			if not solid.intersect_ray(point + view.z * _CLEARANCE, view.z).is_empty():
				return false
	return true
