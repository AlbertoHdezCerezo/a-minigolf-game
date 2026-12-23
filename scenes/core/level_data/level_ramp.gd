class_name LevelRamp
extends RefCounted
## A flexible ramp of a level: it joins a side of tiles on one layer to a side of tiles on
## another, whatever lies between them. How it bends, how it climbs and how wide it is are
## the three things a person tunes. A fixed ramp is a tile; this one is stretched to fit.
##
## [codeblock]
## var ramp := LevelRamp.new(
##     LevelRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
##     LevelRampEnd.new(4, Rect2i(6, 2, 1, 1), GridSide.WEST)
## )
## ramp.curve = 0.5
## level.ramps.append(ramp)
## [/codeblock]

## The most a ramp bends.
const MAX_CURVE: float = 0.9
## The narrowest ramp, in tiles.
const MIN_WIDTH: float = 0.5
## A ramp's width is a whole number of these, in tiles.
const WIDTH_STEP: float = 0.25
## Curve and slope are whole numbers of these: what a level file keeps of them.
const TUNE_STEP: float = 0.01
## The most tiles along one side of the rectangle of tiles an end joins.
const MAX_SIDE: int = 16
## The furthest apart the two ends may be, in tiles: a ramp is built piece by piece over
## every cell it crosses.
const MAX_REACH: int = 64

## Where the ramp starts.
var from: LevelRampEnd
## Where the ramp ends.
var to: LevelRampEnd
## How far the ramp leaves each side straight before it turns to the other, from 0 (a
## straight line between the two sides) to [constant MAX_CURVE].
var curve: float = 0.5
## How the ramp climbs, from 0 (an even slope) to 1 (level at both ends, steepest half way).
var slope: float = 0.0
## How wide the ramp is, in tiles.
var width: float = 1.0


func _init(start: LevelRampEnd = null, end: LevelRampEnd = null) -> void:
	from = start if start != null else LevelRampEnd.new()
	to = end if end != null else LevelRampEnd.new()


## Returns a ramp between the same sides, tuned the same way.
func duplicate() -> LevelRamp:
	var copy := LevelRamp.new(from.duplicate(), to.duplicate())
	copy.curve = curve
	copy.slope = slope
	copy.width = width
	return copy


## Whether [param other] is the same ramp, tuned the same way.
func equals(other: LevelRamp) -> bool:
	return (
		other != null
		and from.equals(other.from)
		and to.equals(other.to)
		and is_equal_approx(curve, other.curve)
		and is_equal_approx(slope, other.slope)
		and is_equal_approx(width, other.width)
	)


## Returns the widest the ramp can be, in tiles: as wide as its longer side, and never
## less than one tile.
func widest() -> float:
	return maxf(1.0, maxi(from.length(), to.length()))


## Whether the ramp can be in a level of [param layers] layers: each end is one side of a
## rectangle of tiles, at most [constant MAX_SIDE] a side, on a layer the level has, and the
## two are at most [constant MAX_REACH] tiles apart.
func fits(layers: int) -> bool:
	for end: LevelRampEnd in [from, to]:
		var size: Vector2i = end.cells.size
		var is_on_a_layer: bool = end.layer >= 0 and end.layer < layers
		var is_a_rectangle: bool = mini(size.x, size.y) >= 1 and maxi(size.x, size.y) <= MAX_SIDE
		if not is_on_a_layer or not is_a_rectangle or not GridSide.SIDES.has(end.side):
			return false
	return from.middle().distance_to(to.middle()) <= MAX_REACH


## Brings curve, slope and width within what a ramp can have, in the steps a level file
## keeps: a ramp read back from its file is the ramp that was written.
func tidy() -> void:
	curve = clampf(snappedf(curve, TUNE_STEP), 0.0, MAX_CURVE)
	slope = clampf(snappedf(slope, TUNE_STEP), 0.0, 1.0)
	width = clampf(snappedf(width, WIDTH_STEP), MIN_WIDTH, widest())
