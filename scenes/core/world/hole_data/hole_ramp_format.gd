class_name HoleRampFormat
extends JsonFormat
## A [HoleRamp] as the JSON object a hole file holds, on one line, and back: its two ends,
## each a side of a rectangle of tiles on a layer, and how it is tuned. A curve, a slope or a
## width left out is that of a new ramp. Whether the hole has those layers, and the grid those
## cells, is [HoleFormat]'s to check.
##
## [codeblock]
## { "from": { "layer": 0, "rect": [2, 0, 2, 0], "side": "east" },
##   "to": { "layer": 4, "rect": [6, 2, 6, 2], "side": "west" },
##   "curve": 0.5, "slope": 0.0, "width": 1.0 }
## [/codeblock]

## The most tiles along one side of the rectangle of tiles an end joins.
const MAX_SIDE: int = 16
## The furthest apart the two ends may be, in tiles: a ramp is built piece by piece over
## every cell it crosses.
const MAX_REACH: float = 64.0

## The decimals written: enough for the steps a ramp is tuned in.
const _DECIMALS: int = 2
const _KEYS: Array[String] = ["from", "to", "curve", "slope", "width"]
const _END_KEYS: Array[String] = ["layer", "rect", "side"]


## Reads a ramp from [param data], as a file holds it.
func ramp_of(data: Variant) -> Parsed:
	var source: Dictionary = data if data is Dictionary else {}
	return _read(source)


func _to_text(value: Variant) -> String:
	if value is not HoleRamp:
		return ""
	var ramp: HoleRamp = value
	return (
		'{ "from": %s, "to": %s, "curve": %s, "slope": %s, "width": %s }'
		% [
			_end_text(ramp.from),
			_end_text(ramp.to),
			String.num(ramp.curve, _DECIMALS),
			String.num(ramp.slope, _DECIMALS),
			String.num(ramp.width, _DECIMALS),
		]
	)


static func _end_text(end: HoleRampEnd) -> String:
	var last: Vector2i = end.cells.end - Vector2i.ONE
	var corners: Array[int] = [end.cells.position.x, end.cells.position.y, last.x, last.y]
	return (
		'{ "layer": %d, "rect": %s, "side": "%s" }'
		% [end.layer, corners, GridSide.name_of(end.side)]
	)


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("a ramp holds only %s." % ", ".join(_KEYS))
	var from: HoleRampEnd = _end_of(source.get("from"))
	var to: HoleRampEnd = _end_of(source.get("to"))
	if from == null or to == null:
		return Parsed.refused(
			(
				(
					"from and to each hold a layer, a side, and a rect of whole numbers"
					+ " [x0, y0, x1, y1], at most %d tiles a side."
				)
				% MAX_SIDE
			)
		)
	if from.layer == to.layer:
		return Parsed.refused("it joins two different layers.")
	if from.middle().distance_to(to.middle()) > MAX_REACH:
		return Parsed.refused("its two ends are at most %d tiles apart." % int(MAX_REACH))
	return _tuned(HoleRamp.new(from, to), source)


## Reads the tuning in [param source] of a ramp between the ends of [param usual].
func _tuned(usual: HoleRamp, source: Dictionary) -> Parsed:
	var curve: Variant = source.get("curve", usual.curve)
	var slope: Variant = source.get("slope", usual.slope)
	var width: Variant = source.get("width", usual.width)
	var widest: float = HoleRamp.widest_between(usual.from, usual.to)
	if not _is_number_within(curve, 0.0, HoleRamp.MAX_CURVE):
		return Parsed.refused("curve is a number from 0 to %s." % HoleRamp.MAX_CURVE)
	if not _is_number_within(slope, 0.0, 1.0):
		return Parsed.refused("slope is a number from 0 to 1.")
	if not _is_number_within(width, HoleRamp.MIN_WIDTH, widest):
		return Parsed.refused("width is a number from %s to %s." % [HoleRamp.MIN_WIDTH, widest])
	return Parsed.of(
		HoleRamp.new(usual.from, usual.to, _number(curve), _number(slope), _number(width))
	)


## Returns the end of a ramp a file holds as [param data], or null when it is not one.
func _end_of(data: Variant) -> HoleRampEnd:
	var source: Dictionary = data if data is Dictionary else {}
	var layer: int = _whole(source.get("layer"))
	var side_name: Variant = source.get("side")
	var side: int = GridSide.from_name(str(side_name))
	var rect: Array = source["rect"] if source.get("rect") is Array else []
	if _has_unknown_key(source, _END_KEYS) or layer < 0 or side == 0 or rect.size() != 4:
		return null
	var corners: Array[int] = []
	for corner: Variant in rect:
		corners.append(_whole(corner))
	if corners.has(_NOT_WHOLE):
		return null
	# Two corners, either way round, as a ground rectangle is read.
	var cells := Rect2i(corners[0], corners[1], 0, 0).expand(Vector2i(corners[2], corners[3]))
	cells.size += Vector2i.ONE
	if maxi(cells.size.x, cells.size.y) > MAX_SIDE:
		return null
	return HoleRampEnd.new(layer, cells, side)
