class_name LevelWaterBuilder
extends RefCounted
## Bakes the water tiles of a level into its waters: one Water for each layer that holds
## water, whatever the number of its tiles. For LevelCourseBuilder, which tells it where
## the water is and builds the ground under it.
##
## [codeblock]
## var builder := LevelWaterBuilder.new(grid)
## builder.add(layer, cell, underside)
## var waters: Array[Water] = builder.waters(meshes_to_reflect)
## [/codeblock]
##
## Each cell of a water is a square of its mesh, cut small enough for a wave to lift it,
## that knows its shore: which of its sides
## and corners touch something that is not water of its layer, and how far the shore is
## at each of its corners. The surface's shader draws the band and calms the water with
## the first, and deepens its colour with the second.

const WATER_SCENE: PackedScene = preload("res://scenes/core/water/water.tscn")
## How far under the surface the sensor goes at most: a falling ball never crosses it in
## one step. It stops at the underside of the block the water lies in.
const SENSOR_DEPTH: float = 0.25
## How far inside the water the sensor's sides stand, so a ball that only touches the
## block the water lies in is not in it.
const SENSOR_INSET: float = 0.005
## How far from a corner a shore is looked for, in tiles: further away the water is as
## deep as it gets.
const SHORE_REACH: int = 3

## How many squares a cell is cut into along each side: a wave is a few of them wide.
const SQUARES: int = 6
## The corners of a square, clockwise from the north-west.
const _CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
## The two triangles of a square, as corners: clockwise seen from above.
const _TRIANGLES: Array[int] = [0, 1, 2, 0, 2, 3]
## The neighbours that make a shore, in the order of their flags: the four sides as
## GridSide has them, then the corners clockwise from the north-east.
const _NEIGHBOURS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(1, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

var _grid: CourseGridData
## The cells that hold water, by layer, each with the height its block goes down to.
var _cells: Dictionary[int, Dictionary] = {}


func _init(grid: CourseGridData) -> void:
	_grid = grid


## Puts water on [param cell] of [param layer], in a block that goes down to the height
## [param underside].
func add(layer: int, cell: Vector2i, underside: float) -> void:
	if not _cells.has(layer):
		_cells[layer] = {}
	_cells[layer][cell] = underside


## The height of the water of [param layer]: a little under the floors of the layer.
func height(layer: int) -> float:
	return layer * _grid.height_step - _grid.water_depth


## The waters of the level, not yet in the tree, from the lowest up. Each reflects
## [param reflected], the meshes of the hole.
func waters(reflected: Array[Mesh]) -> Array[Water]:
	var result: Array[Water] = []
	var layers: Array[int] = _cells.keys()
	layers.sort()
	for layer: int in layers:
		var cells: Array[Vector2i] = []
		cells.assign(_cells[layer].keys())
		cells.sort()
		var water: Water = WATER_SCENE.instantiate()
		water.name = "Water%d" % layer
		water.tile_size = _grid.tile_size
		water.mesh = _mesh(layer, cells)
		water.sensor_boxes = _sensor_boxes(layer, cells)
		water.reflected = reflected
		var reach := Rect2i(cells[0], Vector2i.ONE)
		for cell: Vector2i in cells:
			reach = reach.expand(cell + Vector2i.ONE)
		# A ring of dry cells round the water: past the texture's edge there is no water.
		reach = reach.grow(1)
		water.cells = _cells_texture(cells, reach)
		water.cells_region = Rect2(
			(Vector2(reach.position) - Vector2.ONE * 0.5) * _grid.tile_size,
			Vector2(reach.size) * _grid.tile_size
		)
		result.append(water)
	return result


## The cells of a layer as one flat mesh: see the class for what each square holds.
func _mesh(layer: int, cells: Array[Vector2i]) -> ArrayMesh:
	var top: float = height(layer)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var in_cell := PackedVector2Array()
	var shores := PackedVector2Array()
	var indices := PackedInt32Array()
	var far_shores: Dictionary[Vector2i, float] = {}
	var points: int = SQUARES + 1
	for cell: Vector2i in cells:
		var touched: int = 0
		for index: int in _NEIGHBOURS.size():
			if not _cells[layer].has(cell + _NEIGHBOURS[index]):
				touched |= 1 << index
		var far: Array[float] = []
		for step: Vector2i in _CORNERS:
			if not far_shores.has(cell + step):
				far_shores[cell + step] = _shore_distance(layer, cell + step)
			far.append(far_shores[cell + step])
		# The cell's own points, row by row: its neighbour's shore is not its own, so the
		# two share none.
		var first: int = vertices.size()
		for point: int in points * points:
			var within: Vector2 = Vector2(point % points, point / points) / SQUARES
			var place: Vector2 = (Vector2(cell) + within - Vector2.ONE * 0.5) * _grid.tile_size
			vertices.append(Vector3(place.x, top, place.y))
			normals.append(Vector3.UP)
			in_cell.append(within)
			var far_here: float = lerpf(
				lerpf(far[0], far[1], within.x), lerpf(far[3], far[2], within.x), within.y
			)
			shores.append(Vector2(touched, far_here))
		for square: int in SQUARES * SQUARES:
			for corner: int in _TRIANGLES:
				var step: Vector2i = Vector2i(square % SQUARES, square / SQUARES) + _CORNERS[corner]
				indices.append(first + step.y * points + step.x)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = in_cell
	arrays[Mesh.ARRAY_TEX_UV2] = shores
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## How far the nearest cell without water of [param layer] is from [param corner], in
## tiles: the corner is the north-west one of the cell of that name. SHORE_REACH at most.
func _shore_distance(layer: int, corner: Vector2i) -> float:
	var point: Vector2 = Vector2(corner) - Vector2.ONE * 0.5
	var nearest: float = SHORE_REACH
	for across: int in range(-SHORE_REACH, SHORE_REACH):
		for along: int in range(-SHORE_REACH, SHORE_REACH):
			var cell: Vector2i = corner + Vector2i(along, across)
			if _cells[layer].has(cell):
				continue
			var outside: Vector2 = ((point - Vector2(cell)).abs() - Vector2.ONE * 0.5).max(
				Vector2.ZERO
			)
			nearest = minf(nearest, outside.length())
	return nearest


## The sensor of a layer: a box under each run of cells along a row whose blocks go
## equally far down, no deeper than they do.
func _sensor_boxes(layer: int, cells: Array[Vector2i]) -> Array[AABB]:
	var boxes: Array[AABB] = []
	var tile: float = _grid.tile_size
	var top: float = height(layer)
	var undersides: Dictionary[Vector2i, float] = {}
	undersides.assign(_cells[layer])
	for cell: Vector2i in cells:
		var underside: float = undersides[cell]
		if _is_as_deep(undersides, cell + Vector2i.LEFT, underside):
			continue
		var length: int = 1
		while _is_as_deep(undersides, cell + Vector2i(length, 0), underside):
			length += 1
		var depth: float = minf(SENSOR_DEPTH, top - underside)
		var corner := Vector3(
			(cell.x - 0.5) * tile + SENSOR_INSET, top - depth, (cell.y - 0.5) * tile + SENSOR_INSET
		)
		var size := Vector3(length * tile - SENSOR_INSET * 2.0, depth, tile - SENSOR_INSET * 2.0)
		boxes.append(AABB(corner, size))
	return boxes


## Whether [param cell] holds water in a block that goes down to [param underside].
func _is_as_deep(undersides: Dictionary[Vector2i, float], cell: Vector2i, underside: float) -> bool:
	return undersides.has(cell) and is_equal_approx(undersides[cell], underside)


## The cells of [param reach] as a texture, one texel each: white where there is water.
func _cells_texture(cells: Array[Vector2i], reach: Rect2i) -> ImageTexture:
	var image: Image = Image.create_empty(reach.size.x, reach.size.y, false, Image.FORMAT_R8)
	for cell: Vector2i in cells:
		image.set_pixelv(cell - reach.position, Color.WHITE)
	return ImageTexture.create_from_image(image)
