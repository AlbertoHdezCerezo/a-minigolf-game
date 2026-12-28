class_name PaperCurl
extends Resource
## How one corner of a sheet stands off what it lies on: the sheet is flat up to a line across
## it, and rises from there to the corner. FRONT-06.

## A sheet gives at most this share of its width to the curl, but never less than
## [constant _MIN_REACH].
const _MAX_WIDTH_SHARE: float = 0.48
const _MIN_REACH: float = 36.0

## Which way the sheet rises, across and down it: the two add up to 1 at the corner.
@export var direction: Vector2 = Vector2(0.5, 0.5)
## Where it starts to rise, 0 to 1 along [member direction].
@export_range(0.0, 0.99, 0.01) var start: float = 0.5
## How high the corner stands, in design pixels.
@export var height: float = 0.0


## Returns the curl of [param corner] for a sheet of [param size] that starts [param reach]
## away from it, across and down. Any corner but the top left, where across and down start.
static func of_corner(size: Vector2, corner: Corner, reach: Vector2, rise: float) -> PaperCurl:
	assert(corner != CORNER_TOP_LEFT)
	var is_right: bool = corner != CORNER_BOTTOM_LEFT
	var is_bottom: bool = corner != CORNER_TOP_RIGHT
	var widest: float = maxf(size.x * _MAX_WIDTH_SHARE, _MIN_REACH)
	var slope: Vector2 = size / Vector2(minf(reach.x, widest), reach.y)
	# What the slope adds up to at the corner that peels, so it comes out as 1 there.
	var at_corner: float = (slope.x if is_right else 0.0) + (slope.y if is_bottom else 0.0)
	var curl := PaperCurl.new()
	curl.direction = Vector2(slope.x if is_right else -slope.x, slope.y if is_bottom else -slope.y)
	curl.direction /= at_corner
	curl.start = 1.0 - 1.0 / at_corner
	curl.height = rise
	return curl


## Returns the curl as the shaders take it.
func to_vector() -> Vector4:
	return Vector4(direction.x, direction.y, start, height)
