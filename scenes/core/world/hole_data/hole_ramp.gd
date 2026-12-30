class_name HoleRamp
extends RefCounted
## A flexible ramp of a hole: it joins a side of tiles on one layer to a side of tiles on
## another, whatever lies between them. How it bends, how it climbs and how wide it is are
## the three things a person tunes. A fixed ramp is a tile; this one is stretched to fit.
##
## A ramp is never changed: another takes its place. Copies of a hole share their ramps.
##
## [codeblock]
## var ramp := HoleRamp.new(
##     HoleRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
##     HoleRampEnd.new(4, Rect2i(6, 2, 1, 1), GridSide.WEST)
## )
## hole.ramps.append(ramp)
## [/codeblock]

## The most a ramp bends.
const MAX_CURVE: float = 0.9
## The narrowest ramp, in tiles.
const MIN_WIDTH: float = 0.5
## A ramp's width is a whole number of these, in tiles.
const WIDTH_STEP: float = 0.25
## Curve and slope are whole numbers of these: what a file keeps of them.
const TUNE_STEP: float = 0.01

## Where the ramp starts.
var from: HoleRampEnd
## Where the ramp ends.
var to: HoleRampEnd
## How far the ramp leaves each side straight before it turns to the other, from 0 (a
## straight line between the two sides) to [constant MAX_CURVE].
var curve: float
## How the ramp climbs, from 0 (an even slope) to 1 (level at both ends, steepest half way).
var slope: float
## How wide the ramp is, in tiles: at most as wide as the longer of the sides it joins.
var width: float


## Curve, slope and width are brought to the nearest a ramp can have.
func _init(
	start: HoleRampEnd,
	end: HoleRampEnd,
	bend: float = 0.5,
	climb: float = 0.0,
	tiles_wide: float = 1.0
) -> void:
	from = start
	to = end
	curve = clampf(snappedf(bend, TUNE_STEP), 0.0, MAX_CURVE)
	slope = clampf(snappedf(climb, TUNE_STEP), 0.0, 1.0)
	width = clampf(snappedf(tiles_wide, WIDTH_STEP), MIN_WIDTH, widest_between(from, to))


## Returns the widest a ramp between two ends can be, in tiles.
static func widest_between(start: HoleRampEnd, end: HoleRampEnd) -> float:
	return maxi(start.length(), end.length())


## Returns the same ramp between the same tiles, with them on other layers and [param by]
## cells away.
func moved(from_layer: int, to_layer: int, by: Vector2i) -> HoleRamp:
	var start := HoleRampEnd.new(
		from_layer, Rect2i(from.cells.position + by, from.cells.size), from.side
	)
	var end := HoleRampEnd.new(to_layer, Rect2i(to.cells.position + by, to.cells.size), to.side)
	return HoleRamp.new(start, end, curve, slope, width)


## Whether [param other] is the same ramp, tuned the same way.
func equals(other: HoleRamp) -> bool:
	return (
		other != null
		and from.equals(other.from)
		and to.equals(other.to)
		and is_equal_approx(curve, other.curve)
		and is_equal_approx(slope, other.slope)
		and is_equal_approx(width, other.width)
	)
