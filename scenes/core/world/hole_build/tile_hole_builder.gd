class_name TileHoleBuilder
extends RefCounted
## Bakes a hole built from tiles into the model the game plays: the floors of its tiles,
## the ground generated under them, its border walls, the cup's pocket, its water, the tee
## and the cup.
## One mesh and one collision shape per kind of surface, whatever the size of the hole, so a
## surface has no seam for the ball to catch on and the hole is a handful of draw calls.
##
## [codeblock]
## var build: HoleBuild = TileHoleBuilder.new(library).bake(hole)
## [/codeblock]
##
## The ground is not part of a tile: every covered cell gets a block from its floor down to
## the hole's ground depth, or a slab one step thick where the hole leaves the ground out,
## and nothing is drawn between two blocks that touch. Blocks and walls have an underside,
## and a tile inside the block of a higher one is left out, so a cutout that opens a block
## shows only its filling (SCN-07). Walls are built the same way, from pieces that never
## overlap: a strip along each walled edge, a square in each corner a walled edge reaches, a
## post in each corner where the walls of two neighbours would meet only at a point, and the
## tile's own blocks cut clear of them all. So a wall that turns a corner has no gap,
## whichever tiles carry it. A tile the library does not know is left out: the hole's checks
## report it. ARC-05, LVL-04, SCN-03, FLOW-01, BALL-05.
##
## A water tile has no floor: its cell gets the ground alone, up to the height of the water,
## and TileWaterBaker makes the water of each layer from its cells.

## How far below the lowest floor the ball counts as lost.
const OUT_OF_BOUNDS_MARGIN: float = 0.25
const FLOOR_MATERIAL: Material = preload("res://scenes/core/world/hole_build/floor.tres")
const GROUND_MATERIAL: Material = preload("res://scenes/core/world/hole_build/ground.tres")
const WALLS_MATERIAL: Material = preload("res://scenes/core/world/hole_build/walls.tres")
const CUP_MATERIAL: Material = preload("res://scenes/core/world/cup/cup.tres")
const WALLS_PHYSICS: PhysicsMaterial = preload(
	"res://scenes/core/world/hole_build/walls_physics.tres"
)
const TEE_SCENE: PackedScene = preload("res://scenes/core/world/tee/tee.tscn")
const CUP_SCENE: PackedScene = preload("res://scenes/core/world/cup/cup.tscn")

## The sides of the cup's rim, as many as its liner: a multiple of four, so a point of the
## rim faces each edge of the tile.
const _CUP_SEGMENTS: int = Cup.LINER_SEGMENTS
@warning_ignore("integer_division")
const _CUP_SEGMENTS_PER_SIDE: int = _CUP_SEGMENTS / GridSide.TURNS
## The undersides of the blocks and the walls: drawn only where a cutout opens one, and never
## touched.
const _UNDERSIDE: StringName = &"underside"
const _FLOOR: StringName = &"floor"
const _GROUND: StringName = &"ground"
const _CUP: StringName = &"cup"
const _WALLS: StringName = &"walls"
## The tops of the cells of water: part of no surface, kept for the bounds.
const _WATER: StringName = &"water"

var _library: CourseTileLibrary
var _grid: CourseGridData
var _hole: HoleData
var _ground: PrismMesher
var _walls: PrismMesher
var _waters: TileWaterBaker
## The tiles that cover each cell, on every layer.
var _covering: Dictionary[Vector2i, Array] = {}
## The height the ground goes down to.
var _bottom: float


func _init(library: CourseTileLibrary) -> void:
	_library = library
	_grid = library.grid


## Returns [param hole] as a build, not yet in the tree. A hole without a tee or a cup
## gives a build without one: it can be shown, not played.
func bake(hole: HoleData) -> HoleBuild:
	_hole = hole
	_ground = PrismMesher.new()
	_walls = PrismMesher.new()
	_waters = TileWaterBaker.new(_grid)
	_bottom = (_lowest_layer() - hole.ground_depth) * _grid.height_step
	var build := HoleBuild.new()
	build.name = &"HoleBuild"
	for placement: _Placement in _placements():
		if not _is_buried(placement):
			_add_tile(build, placement)
	var floors: PackedVector3Array = _ground.triangles(_FLOOR)
	var walls: PackedVector3Array = _walls.triangles(_WALLS)
	var ground: MeshInstance3D = _add_surface(
		build,
		&"Floor",
		[floors, _ground.triangles(_GROUND), _ground.triangles(_CUP)],
		[FLOOR_MATERIAL, GROUND_MATERIAL, CUP_MATERIAL],
		HoleBuild.GROUND_LAYER,
		null
	)
	var border: MeshInstance3D = _add_surface(
		build, &"Walls", [walls], [WALLS_MATERIAL], HoleBuild.WALLS_LAYER, WALLS_PHYSICS
	)
	var undersides: ArrayMesh = _mesh(
		[_ground.triangles(_UNDERSIDE), _walls.triangles(_UNDERSIDE)],
		[GROUND_MATERIAL, WALLS_MATERIAL]
	)
	if undersides.get_surface_count() > 0:
		var underside := MeshInstance3D.new()
		underside.name = &"Underside"
		underside.mesh = undersides
		underside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		build.add_child(underside)
	var reflected: Array[Mesh] = []
	if ground != null:
		reflected.append(ground.mesh)
	if border != null:
		reflected.append(border.mesh)
	build.waters = _waters.bake(reflected)
	for water: Water in build.waters:
		build.add_child(water)
	if ground != null and build.waters.is_empty():
		# Only the ball and the border walls cast a shadow: a raised deck shades nothing. But
		# water lies deep between its banks: without theirs, the shadow of a wall on a bank
		# would lie on the water as a band of its own, away from the bank.
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floors.append_array(_ground.triangles(_WATER))
	build.playing_bounds = _bounds(floors, walls)
	build.out_of_bounds_height = build.playing_bounds.position.y - OUT_OF_BOUNDS_MARGIN
	return build


## The tiles of the hole where it puts them, from the lowest layer up, and which of them
## cover each cell.
func _placements() -> Array[_Placement]:
	var placements: Array[_Placement] = []
	_covering.clear()
	for layer: int in _hole.layers.size():
		var cells: Array[Vector2i] = _hole.layers[layer].tiles.keys()
		cells.sort()
		for cell: Vector2i in cells:
			var placed: HoleTile = _hole.layers[layer].tiles[cell]
			var tile: CourseTile = _library.find(placed.tile)
			if tile == null:
				continue
			var placement := _Placement.new(tile, placed, cell, layer, _grid)
			placements.append(placement)
			for covered: Vector2i in placement.cells:
				if not _covering.has(covered):
					_covering[covered] = []
				_covering[covered].append(placement)
	return placements


## The lowest layer that holds a tile, or 0 in an empty hole.
func _lowest_layer() -> int:
	for layer: int in _hole.layers.size():
		if not _hole.layers[layer].tiles.is_empty():
			return layer
	return 0


func _add_tile(build: HoleBuild, placement: _Placement) -> void:
	var tile: CourseTile = placement.tile
	if tile.kind == CourseTile.Kind.WATER:
		_add_water(placement)
		return
	# Only the first cup is a cup: another cup tile is plain floor, as another tee is.
	var is_cup: bool = tile.marker == CourseTile.Marker.CUP and build.cup == null
	for along: int in tile.size.x:
		for across: int in tile.size.y:
			_add_ground(placement, Vector2i(along, across), not is_cup)
	_add_walls(placement)
	match tile.marker:
		CourseTile.Marker.TEE when build.tee == null:
			build.tee = TEE_SCENE.instantiate()
			build.tee.position = placement.in_space(Vector2.ZERO)
			build.add_child(build.tee)
		CourseTile.Marker.CUP when build.cup == null:
			build.cup = CUP_SCENE.instantiate()
			build.cup.position = placement.in_space(Vector2.ZERO)
			build.add_child(build.cup)
			_add_pocket(build.cup)
		_:
			pass


## The block under a water tile, which is one cell: the ground up to the height of the
## water, with no floor on it and nothing for the ball to land on. It goes as far down as a
## floor's would.
func _add_water(placement: _Placement) -> void:
	var half: float = _grid.tile_size * 0.5
	var top: float = _waters.height(placement.layer)
	var bottom: float = _bottom
	if not _hole.has_ground(placement.cell):
		bottom = (placement.layer - 1) * _grid.height_step
	var outline: PackedVector2Array = (
		placement
		. outline(
			PackedVector2Array(
				[
					Vector2(-half, -half),
					Vector2(half, -half),
					Vector2(half, half),
					Vector2(-half, half),
				]
			)
		)
	)
	var tops := PackedFloat64Array([top, top, top, top])
	var bottoms := PackedFloat64Array([bottom, bottom, bottom, bottom])
	_ground.add_prism(outline, tops, bottoms, _WATER, _GROUND, _UNDERSIDE)
	_waters.add(placement.layer, placement.cell, bottom)


## The block under one cell of a tile: the ground, with the tile's floor on top unless the
## cup's pocket is cut there.
func _add_ground(placement: _Placement, tile_cell: Vector2i, has_floor: bool) -> void:
	var half: float = _grid.tile_size * 0.5
	var centre: Vector2 = Vector2(tile_cell) * _grid.tile_size
	var corners := PackedVector2Array(
		[
			centre + Vector2(-half, -half),
			centre + Vector2(half, -half),
			centre + Vector2(half, half),
			centre + Vector2(-half, half),
		]
	)
	var cell: Vector2i = placement.cell + GridSide.rotated_cell(tile_cell, placement.turns)
	var tops: PackedFloat64Array = placement.heights(corners)
	var bottoms := PackedFloat64Array()
	for top: float in tops:
		bottoms.append(_bottom if _hole.has_ground(cell) else top - _grid.height_step)
	_ground.add_prism(
		placement.outline(corners), tops, bottoms, _FLOOR if has_floor else &"", _GROUND, _UNDERSIDE
	)


## Whether solid ground under higher tiles fills the whole of `placement`: it is inside their
## blocks, where only a cutout would show it.
func _is_buried(placement: _Placement) -> bool:
	var top: int = placement.layer + placement.tile.rise
	return placement.cells.all(
		func(cell: Vector2i) -> bool:
			return (
				_hole.has_ground(cell)
				and _covering[cell].any(func(other: _Placement) -> bool: return other.layer > top)
			)
	)


## The border walls of a tile and its own blocks, as pieces that do not overlap.
func _add_walls(placement: _Placement) -> void:
	var tile: CourseTile = placement.tile
	var sides: int = GridSide.rotated(placement.walled, -placement.turns)
	var posts: Array[int] = _corner_posts(placement)
	var thickness: float = _grid.wall_thickness
	var reach := Rect2(Vector2.ONE * -_grid.tile_size * 0.5, Vector2(tile.size) * _grid.tile_size)
	var inner: Rect2 = reach.grow(-thickness)
	# The tile cut in three along each axis: a walled edge fills its strip, and a corner
	# is filled when a walled edge reaches it or it needs a post.
	var columns: Array[Vector2] = [
		Vector2(reach.position.x, inner.position.x),
		Vector2(inner.position.x, inner.end.x),
		Vector2(inner.end.x, reach.end.x),
	]
	var rows: Array[Vector2] = [
		Vector2(reach.position.y, inner.position.y),
		Vector2(inner.position.y, inner.end.y),
		Vector2(inner.end.y, reach.end.y),
	]
	var column_sides: Array[int] = [GridSide.WEST, 0, GridSide.EAST]
	var row_sides: Array[int] = [GridSide.NORTH, 0, GridSide.SOUTH]
	var pieces: Array[PackedVector2Array] = []
	for column: int in columns.size():
		for row: int in rows.size():
			var here: int = column_sides[column] | row_sides[row]
			if here & sides == 0 and not posts.has(here):
				continue
			var from := Vector2(columns[column].x, rows[row].x)
			var to := Vector2(columns[column].y, rows[row].y)
			pieces.append(
				PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
			)
	for block: PackedVector2Array in tile.blocks:
		var parts: Array[PackedVector2Array] = [block]
		for piece: PackedVector2Array in pieces:
			parts = _cut(parts, piece)
		pieces.append_array(parts)
	for piece: PackedVector2Array in pieces:
		var floors: PackedFloat64Array = placement.heights(piece)
		var tops := PackedFloat64Array()
		for height: float in floors:
			tops.append(height + _grid.wall_height)
		_walls.add_prism(placement.outline(piece), tops, floors, _WALLS, _WALLS, _UNDERSIDE)


## What is left of [param parts] outside [param cover]. A hole is dropped (the clipper lists
## it clockwise): it would take a block that wholly surrounds a wall piece, and no tile has one.
func _cut(parts: Array[PackedVector2Array], cover: PackedVector2Array) -> Array[PackedVector2Array]:
	var rest: Array[PackedVector2Array] = []
	for part: PackedVector2Array in parts:
		for piece: PackedVector2Array in Geometry2D.clip_polygons(part, cover):
			if not Geometry2D.is_polygon_clockwise(piece):
				rest.append(piece)
	return rest


## The floor of the cup's tile with the pocket cut into it: the rim from the tile's edge to
## the cup, the pocket's wall and its bottom. The rim's triangles reach the tile's edge only at
## its four corners, so the edge it shares with a neighbour is one whole edge on both sides
## and the ball rolls over it as over any other join.
func _add_pocket(cup: Cup) -> void:
	var centre: Vector3 = cup.position
	var half: float = _grid.tile_size * 0.5
	var down: Vector3 = Vector3.DOWN * cup.depth
	var corners: Array[Vector3] = []
	for turn: int in GridSide.TURNS:
		var diagonal: float = TAU * (turn + 0.5) / GridSide.TURNS
		corners.append(centre + Vector3(signf(cos(diagonal)), 0.0, signf(sin(diagonal))) * half)
	for segment: int in _CUP_SEGMENTS:
		var from: Vector3 = centre + _around(segment) * cup.radius
		var to: Vector3 = centre + _around(segment + 1) * cup.radius
		# Each corner holds the quarter of the rim that faces it.
		@warning_ignore("integer_division")
		var corner: Vector3 = corners[segment / _CUP_SEGMENTS_PER_SIDE]
		_ground.add_triangle(_FLOOR, corner, from, to, Vector3.UP)
		var inward: Vector3 = centre - (from + to) * 0.5
		_ground.add_triangle(_CUP, from, to, to + down, inward)
		_ground.add_triangle(_CUP, from, to + down, from + down, inward)
		_ground.add_triangle(_CUP, centre + down, from + down, to + down, Vector3.UP)
	for turn: int in GridSide.TURNS:
		# What is left between two corners: the triangle to the rim's point facing that edge.
		var facing: Vector3 = centre + _around(turn * _CUP_SEGMENTS_PER_SIDE) * cup.radius
		var before: Vector3 = corners[(turn + GridSide.TURNS - 1) % GridSide.TURNS]
		_ground.add_triangle(_FLOOR, before, corners[turn], facing, Vector3.UP)


## The direction of the start of [param segment] round the cup.
func _around(segment: int) -> Vector3:
	var angle: float = TAU * segment / _CUP_SEGMENTS
	return Vector3(cos(angle), 0.0, sin(angle))


## Adds a mesh with one surface per list of triangles, and a body with one collision shape
## of them all. Returns the mesh, or null when there are no triangles: nothing is added.
func _add_surface(
	build: HoleBuild,
	surface_name: StringName,
	surfaces: Array[PackedVector3Array],
	materials: Array[Material],
	layer: int,
	physics: PhysicsMaterial,
) -> MeshInstance3D:
	var faces := PackedVector3Array()
	for surface: PackedVector3Array in surfaces:
		faces.append_array(surface)
	if faces.is_empty():
		return null
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = surface_name
	mesh_instance.mesh = _mesh(surfaces, materials)
	build.add_child(mesh_instance)
	var body := StaticBody3D.new()
	body.name = &"Body"
	body.collision_layer = layer
	body.collision_mask = 0
	body.physics_material_override = physics
	mesh_instance.add_child(body)
	var shape := ConcavePolygonShape3D.new()
	# A thin triangle seen from behind must still stop the ball.
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = &"Shape"
	collision.shape = shape
	body.add_child(collision)
	return mesh_instance


## One mesh of the surfaces that hold something, each with its material.
func _mesh(surfaces: Array[PackedVector3Array], materials: Array[Material]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for index: int in surfaces.size():
		if surfaces[index].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surfaces[index]
		arrays[Mesh.ARRAY_NORMAL] = PrismMesher.normals(surfaces[index])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[index])
	return mesh


## The box round the floors, the water and the walls: the playing surfaces, without the
## ground below.
func _bounds(floors: PackedVector3Array, walls: PackedVector3Array) -> AABB:
	if floors.is_empty():
		return AABB()
	var bounds := AABB(floors[0], Vector3.ZERO)
	for corner: Vector3 in floors:
		bounds = bounds.expand(corner)
	for corner: Vector3 in walls:
		bounds = bounds.expand(corner)
	return bounds


## The corners of a tile that need a post, each as its two sides of the tile: where the tile
## has no wall of its own, and the walls of the two neighbours across those sides end at the
## corner and touch only at a point. The post joins them.
func _corner_posts(placement: _Placement) -> Array[int]:
	var posts: Array[int] = []
	var sides: int = GridSide.rotated(placement.walled, -placement.turns)
	for index: int in GridSide.SIDES.size():
		var first: int = GridSide.SIDES[index]
		var second: int = GridSide.SIDES[(index + 1) % GridSide.SIDES.size()]
		if sides & (first | second) != 0:
			continue
		var cell: Vector2i = placement.corner_cell(first | second)
		var corner: Vector2 = placement.corner(first | second, _grid.tile_size)
		var place: Vector2 = placement.outline(PackedVector2Array([corner]))[0]
		var height: float = placement.height(corner)
		var across: int = GridSide.rotated(first, placement.turns)
		var beside: int = GridSide.rotated(second, placement.turns)
		if (
			_has_wall_ending_at(cell + GridSide.offset(across), beside, place, height)
			and _has_wall_ending_at(cell + GridSide.offset(beside), across, place, height)
		):
			posts.append(first | second)
	return posts


## Whether a tile on [param cell] carries a wall on its [param side] of the world, standing
## at [param height] where it ends at [param place] on the ground.
func _has_wall_ending_at(cell: Vector2i, side: int, place: Vector2, height: float) -> bool:
	if not _covering.has(cell):
		return false
	for placement: _Placement in _covering[cell]:
		if (
			placement.walled & side != 0
			and not placement.cells.has(cell + GridSide.offset(side))
			and is_equal_approx(placement.floor_at(place), height)
		):
			return true
	return false


## One tile where the hole puts it: turns points of the tile into points of the world.
class _Placement:
	extends RefCounted
	var tile: CourseTile
	var cell: Vector2i
	var layer: int
	var turns: int
	## The sides of the world whose edge carries a wall: those the hole switched on that
	## the tile can carry.
	var walled: int
	## The cells of the hole the tile covers.
	var cells: Array[Vector2i] = []
	var _origin: Vector3
	var _length: float
	var _climb: float

	func _init(
		course_tile: CourseTile, placed: HoleTile, at: Vector2i, on_layer: int, grid: CourseGridData
	) -> void:
		tile = course_tile
		cell = at
		layer = on_layer
		turns = posmod(placed.turns, GridSide.TURNS)
		walled = placed.walls & course_tile.wall_sides_at(turns)
		for step: Vector2i in course_tile.cells_at(turns):
			cells.append(at + step)
		_origin = Vector3(at.x * grid.tile_size, layer * grid.height_step, at.y * grid.tile_size)
		_length = course_tile.size.x * grid.tile_size
		_climb = course_tile.rise * grid.height_step
		# A tile starts half a cell west of the centre of its first cell.
		_origin.y += _climb * 0.5 * grid.tile_size / _length

	## The height of the tile's floor at [param point] of the tile (x, z): it climbs evenly
	## from its west edge to its east edge.
	func height(point: Vector2) -> float:
		return _origin.y + _climb * point.x / _length

	## The heights of the floor at each of [param points].
	func heights(points: PackedVector2Array) -> PackedFloat64Array:
		var result := PackedFloat64Array()
		for point: Vector2 in points:
			result.append(height(point))
		return result

	## [param points] of the tile as places on the ground of the world (x, z).
	func outline(points: PackedVector2Array) -> PackedVector2Array:
		var result := PackedVector2Array()
		for point: Vector2 in points:
			var turned: Vector2 = point
			for turn: int in turns:
				turned = Vector2(-turned.y, turned.x)
			result.append(Vector2(_origin.x, _origin.z) + turned)
		return result

	## The height of the tile's floor at [param place], a place on the ground of the world.
	func floor_at(place: Vector2) -> float:
		var point: Vector2 = place - Vector2(_origin.x, _origin.z)
		for turn: int in turns:
			point = Vector2(point.y, -point.x)
		return height(point)

	## The corner of the tile between two of its sides, given together as [param sides]:
	## a point of the tile.
	func corner(sides: int, tile_size: float) -> Vector2:
		var half: float = tile_size * 0.5
		return Vector2(
			-half if sides & GridSide.WEST != 0 else tile.size.x * tile_size - half,
			-half if sides & GridSide.NORTH != 0 else tile.size.y * tile_size - half
		)

	## The cell of the hole that holds the corner of the tile between [param sides].
	func corner_cell(sides: int) -> Vector2i:
		var step := Vector2i(
			0 if sides & GridSide.WEST != 0 else tile.size.x - 1,
			0 if sides & GridSide.NORTH != 0 else tile.size.y - 1
		)
		return cell + GridSide.rotated_cell(step, turns)

	## [param point] of the tile, on its floor, as a place in the world.
	func in_space(point: Vector2) -> Vector3:
		var on_ground: Vector2 = outline(PackedVector2Array([point]))[0]
		return Vector3(on_ground.x, height(point), on_ground.y)
