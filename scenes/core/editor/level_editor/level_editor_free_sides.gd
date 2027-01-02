class_name LevelEditorFreeSides
extends RefCounted
## Which sides of tiles on one layer a flexible ramp can join: a side is free when a tile
## stands on every cell along it, with its floor level there and the middle of its edge open,
## and no tile of the layer and no ramp is across it. Whether the ramp then fits between what stands
## on other layers is not looked at. EDIT-09, TILE-14.
##
## [codeblock]
## var sides := LevelEditorFreeSides.new(hole, 0, library)
## sides.of(sides.tiles_within(area)) & GridSide.EAST != 0
## [/codeblock]

## How far inside its edge a tile is looked at for a block that closes it, in tiles.
const _INSIDE: float = 0.02

var _hole: HoleData
var _layer: int
var _grid: CourseGridData
## The tile over each cell of the layer.
var _covering: Dictionary[Vector2i, PlacedTile] = {}


func _init(hole: HoleData, layer: int, library: CourseTileLibrary) -> void:
	_hole = hole
	_layer = layer
	_grid = library.grid
	var tiles: Dictionary[Vector2i, HoleTile] = hole.layers[layer].tiles
	for cell: Vector2i in tiles:
		var tile: CourseTile = library.find(tiles[cell].tile)
		if tile == null:
			continue
		var placed := PlacedTile.new(tile, tiles[cell], cell, layer, _grid)
		for covered: Vector2i in placed.cells:
			_covering[covered] = placed


## Returns the smallest rectangle round the tiles in [param area], or one with no area when
## there are none.
func tiles_within(area: Rect2i) -> Rect2i:
	var found := Rect2i()
	for cell: Vector2i in _covering:
		if area.has_point(cell):
			var here := Rect2i(cell, Vector2i.ONE)
			found = found.merge(here) if found.has_area() else here
	return found


## Returns the tile over [param cell], or null.
func tile_over(cell: Vector2i) -> PlacedTile:
	return _covering.get(cell)


## Returns the free sides of [param tiles], a rectangle of cells, as GridSide flags. One
## longer than a ramp can join has none.
func of(tiles: Rect2i) -> int:
	if not tiles.has_area() or maxi(tiles.size.x, tiles.size.y) > HoleRampFormat.MAX_SIDE:
		return 0
	var free: int = 0
	for side: int in GridSide.SIDES:
		var cells: Array[Vector2i] = HoleRampEnd.new(_layer, tiles, side).cells_along()
		if cells.all(_is_free.bind(side)):
			free |= side
	return free


func _is_free(cell: Vector2i, side: int) -> bool:
	var tile: PlacedTile = _covering.get(cell)
	if tile == null or tile.tile.kind == CourseTile.Kind.WATER:
		return false
	if _covering.has(cell + GridSide.offset(side)) or _has_ramp(cell, side):
		return false
	var out := Vector2(GridSide.offset(side))
	var along := Vector2(-out.y, out.x)
	for end: float in [-0.5, 0.5]:
		var corner: Vector2 = (Vector2(cell) + out * 0.5 + along * end) * _grid.tile_size
		if not is_equal_approx(tile.floor_at(corner), _layer * _grid.height_step):
			return false
	var inside: Vector2 = (Vector2(cell) + out * (0.5 - _INSIDE)) * _grid.tile_size
	var point: Vector2 = tile.in_tile(PackedVector2Array([inside]))[0]
	return not tile.tile.blocks.any(
		func(block: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(point, block)
	)


func _has_ramp(cell: Vector2i, side: int) -> bool:
	for ramp: HoleRamp in _hole.ramps:
		for end: HoleRampEnd in [ramp.from, ramp.to]:
			if end.layer == _layer and end.side == side and cell in end.cells_along():
				return true
	return false
