class_name HoleBuild
extends Node3D
## A baked hole: its floor and walls, the tee, the cup, the area the camera must frame and the
## height below which the ball is lost. Made by TileHoleBuilder from a hole of tiles: the
## rest of the game only uses this class, never the nodes inside it. LVL-01, LVL-02, LVL-04,
## LVL-05, SCN-01, SCN-03, FLOW-01, FLOW-04, BALL-05, ARC-05.

## The physics layer of every surface the ball rolls on.
const GROUND_LAYER: int = 1 << 0
## The physics layer of the walls the ball bounces off.
const WALLS_LAYER: int = 1 << 1

const _FOCUSED_LAYER: StringName = &"focused_layer"

## Where the ball starts and comes back to (FLOW-01, FLOW-03).
@export var tee: Tee
## The cup the ball must drop into (BALL-05).
@export var cup: Cup
## The playing surfaces and their walls, without the blocks below (SCN-03).
@export var playing_bounds: AABB
## Below this height the ball has left the hole (FLOW-04).
@export var out_of_bounds_height: float

## The waters of the hole: one for each height that holds water. A ball that falls into one
## is lost.
var waters: Array[Water] = []

## The tiles that show, each at its [member PlacedTile.number] less one: not those buried in the
## ground of a higher one.
var tiles: Array[PlacedTile] = []

## The stretches of the flexible ramps, each ramp's in order from its start. Their numbers go on
## from those of the tiles.
var ramps: Array[HoleRampPiece] = []


## Returns its floors, ground and walls as triangles, to look for what a ray meets.
func solids() -> Array[TriangleMesh]:
	var found: Array[TriangleMesh] = []
	for child: Node in get_children():
		var shown := child as MeshInstance3D
		if shown != null:
			found.append(shown.mesh.generate_triangle_mesh())
	return found


## Shows what stands on [param layer] in its colours and greys out the rest, but for
## the tee and the flag: they are where the hole starts and ends, whatever the layer. A
## flexible ramp stands on the layers of its two ends. Below 0, all of the hole has its
## colours. For a build in the tree. EDIT-05.
func focus_layer(layer: int) -> void:
	for child: Node in get_children():
		var shown := child as GeometryInstance3D
		if shown != null:
			shown.set_instance_shader_parameter(_FOCUSED_LAYER, float(layer))
	for water: Water in waters:
		water.focus_layer(layer)
