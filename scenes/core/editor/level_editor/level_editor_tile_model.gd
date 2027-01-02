class_name LevelEditorTileModel
extends RefCounted
## Bakes a tile on its own, as the game bakes a hole, to be looked at and not played: for the
## picture of the tile and for the editor's cursor. TILE-07, EDIT-04.


## Returns [param tile] turned [param quarter_turns], on the cell in the middle of the world
## and on the lowest layer, with a slab one step thick under it. It is not in the tree yet.
static func bake(tile: CourseTile, quarter_turns: int, grid: CourseGridData) -> HoleBuild:
	# The builder takes a hole, which names its tiles: a library of this one tile, and a
	# hole of it alone with no ground under it but a thin slab.
	var library := CourseTileLibrary.new()
	library.grid = grid
	library.tiles = [tile]
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(tile.id, quarter_turns))
	for cell: Vector2i in tile.cells_at(quarter_turns):
		hole.set_ground(cell, false)
	var build: HoleBuild = TileHoleBuilder.new(library).bake(hole)
	# A picture needs no flag and nothing for a ball to touch. The build is not in the
	# tree yet, so they can go at once.
	if build.cup != null:
		build.cup.free()
	for body: Node in build.find_children("*", "CollisionObject3D", true, false):
		body.free()
	return build
