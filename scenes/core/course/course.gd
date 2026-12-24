class_name Course
extends Node3D
## A baked hole: its floor and walls, the tee, the cup, the area the camera must frame and the
## height below which the ball is lost. Made by CourseBaker today, by a tile compiler later: the
## rest of the game only uses this class, never the nodes inside it. LVL-01, LVL-02, LVL-04,
## LVL-05, SCN-01, SCN-03, FLOW-01, FLOW-04, BALL-05, ARC-05.

## The physics layer of every surface the ball rolls on.
const GROUND_LAYER: int = 1 << 0
## The physics layer of the walls the ball bounces off.
const WALLS_LAYER: int = 1 << 1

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
## What stands on each cell of the hole, for whoever must know what hides the ball. Null
## for a hole that is not built on the grid: the physics is asked instead.
var occlusion_grid: OcclusionGrid
