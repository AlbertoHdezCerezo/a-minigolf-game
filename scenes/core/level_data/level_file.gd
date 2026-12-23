class_name LevelFile
extends RefCounted
## A level as a file: one readable JSON text, one tile and one ramp per line so changes stay
## small. Reading checks every field and its limits, because a level file is written by
## people, by agents and by the editor at runtime: a file that does not pass is refused
## whole, with a message.
##
## [codeblock]
## var file: LevelFile = LevelFile.read("res://resources/core/levels/first_steps.json")
## if file.level == null:
##     push_error(file.error)
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1
## The most layers a level may have.
const MAX_LAYERS: int = 32
## The most tiles a level may have.
const MAX_TILES: int = 4096
## The furthest a cell may be from the origin, in cells.
const MAX_COORDINATE: int = 512
## The deepest the ground may go, in height steps.
const MAX_GROUND_DEPTH: int = 64
## The longest name of a level, and the longest id of a tile or a biome.
const MAX_NAME_LENGTH: int = 64
## The ground mode of a rectangle with no ground under its tiles.
const GROUND_NONE: String = "none"

## The most cells a level may leave without ground.
const MAX_OPEN_CELLS: int = 4096
## The most flexible ramps in a level.
const MAX_RAMPS: int = 64
## The most tiles along one side of the rectangle a ramp joins.
const MAX_RAMP_SIDE: int = LevelRamp.MAX_SIDE
## The furthest apart the two ends of a ramp may be, in tiles.
const MAX_RAMP_REACH: int = LevelRamp.MAX_REACH

# How far past a limit a number may be and still be read as the limit: a number written
# to a few digits.
const _NUMBER_SLACK: float = 0.0001

const _ID_PATTERN: String = "^[a-z0-9_]+\\z"
const _LEVEL_KEYS: Array[String] = [
	"version", "name", "biome", "ground_depth", "layers", "ground", "ramps"
]
const _LAYER_KEYS: Array[String] = ["tiles"]
const _TILE_KEYS: Array[String] = ["x", "y", "tile", "rot", "walls"]
const _GROUND_KEYS: Array[String] = ["rect", "mode"]
const _RAMP_KEYS: Array[String] = ["from", "to", "curve", "slope", "width"]
const _RAMP_END_KEYS: Array[String] = ["layer", "rect", "side"]
## What _whole returns for a value that is not a whole number: further out than any limit.
const _NOT_WHOLE: int = -(1 << 30)
## Numbers further from 0 than this are not read as whole numbers.
const _LARGEST_WHOLE: float = 1000000.0

## The level read, or null when the text was refused.
var level: LevelData
## Why the text was refused; empty when it was not.
var error: String = ""

var _tile_count: int = 0


## Reads the level saved at [param path]. The result holds the level, or the reason it was
## refused.
static func read(path: String) -> LevelFile:
	if not FileAccess.file_exists(path):
		var missing := LevelFile.new()
		missing.error = "There is no level file at %s." % path
		return missing
	return parse(FileAccess.get_file_as_string(path))


## Reads a level from [param text]. The result holds the level, or the reason it was refused.
static func parse(text: String) -> LevelFile:
	var file := LevelFile.new()
	var json := JSON.new()
	if json.parse(text) != OK:
		file.error = "Not JSON: %s (line %d)." % [json.get_error_message(), json.get_error_line()]
		return file
	file.error = file._read_level(json.data)
	if not file.error.is_empty():
		file.level = null
	return file


## Saves [param level] at [param path], making its folder if needed. A level that could not
## be read back (too many tiles, a cell too far out) is not saved: ERR_INVALID_DATA. The file
## is written beside the old one and then takes its place, so a failed save loses nothing.
static func write(level: LevelData, path: String) -> Error:
	var text: String = to_text(level)
	if parse(text).level == null:
		return ERR_INVALID_DATA
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var draft: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(draft, path)


## Returns [param level] as the text of its file: tiles sorted by row then column, one per
## line, and the cells without ground gathered into rectangles.
static func to_text(level: LevelData) -> String:
	var lines := PackedStringArray()
	lines.append("{")
	lines.append('\t"version": %d,' % VERSION)
	lines.append('\t"name": %s,' % JSON.stringify(level.name))
	lines.append('\t"biome": %s,' % JSON.stringify(String(level.biome)))
	lines.append('\t"ground_depth": %d,' % level.ground_depth)
	lines.append('\t"layers": [')
	for index: int in level.layers.size():
		var is_last: bool = index == level.layers.size() - 1
		lines.append_array(_layer_lines(level.layers[index], is_last))
	lines.append("\t],")
	lines.append('\t"ground": [')
	var rects: Array[Rect2i] = _rectangles(level.open_ground.keys())
	for index: int in rects.size():
		var rect: Rect2i = rects[index]
		var corners: Array[int] = [rect.position.x, rect.position.y, rect.end.x - 1, rect.end.y - 1]
		var comma: String = "" if index == rects.size() - 1 else ","
		lines.append('\t\t{ "rect": %s, "mode": "%s" }%s' % [corners, GROUND_NONE, comma])
	# A level without ramps is written as it always was.
	lines.append("\t]" if level.ramps.is_empty() else "\t],")
	if not level.ramps.is_empty():
		lines.append('\t"ramps": [')
		for index: int in level.ramps.size():
			var comma: String = "" if index == level.ramps.size() - 1 else ","
			lines.append("\t\t%s%s" % [_ramp_line(level.ramps[index]), comma])
		lines.append("\t]")
	lines.append("}")
	return "\n".join(lines) + "\n"


static func _ramp_line(ramp: LevelRamp) -> String:
	return (
		'{ "from": %s, "to": %s, "curve": %s, "slope": %s, "width": %s }'
		% [
			_ramp_end_text(ramp.from),
			_ramp_end_text(ramp.to),
			_number(ramp.curve),
			_number(ramp.slope),
			_number(ramp.width),
		]
	)


static func _ramp_end_text(end: LevelRampEnd) -> String:
	var cells: Rect2i = end.cells
	var corners: Array[int] = [cells.position.x, cells.position.y, cells.end.x - 1, cells.end.y - 1]
	return (
		'{ "layer": %d, "rect": %s, "side": "%s" }'
		% [end.layer, corners, GridSide.name_of(end.side)]
	)


## A number as a file spells it: to the hundredth, without zeros at its end.
static func _number(value: float) -> String:
	var text: String = "%.2f" % value
	return text.rstrip("0").rstrip(".") if text.contains(".") else text


static func _layer_lines(layer: LevelLayer, is_last: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	var end: String = "] }" if is_last else "] },"
	if layer.tiles.is_empty():
		lines.append('\t\t{ "tiles": [%s' % end)
		return lines
	lines.append('\t\t{ "tiles": [')
	var cells: Array[Vector2i] = layer.tiles.keys()
	cells.sort_custom(_is_before)
	for index: int in cells.size():
		var cell: Vector2i = cells[index]
		var tile: LevelTile = layer.tiles[cell]
		var walls: String = ", ".join(Array(GridSide.names_of(tile.walls)).map(JSON.stringify))
		var comma: String = "" if index == cells.size() - 1 else ","
		lines.append(
			(
				'\t\t\t{ "x": %d, "y": %d, "tile": %s, "rot": %d, "walls": [%s] }%s'
				% [cell.x, cell.y, JSON.stringify(String(tile.tile)), tile.turns, walls, comma]
			)
		)
	lines.append("\t\t%s" % end)
	return lines


## Row by row, then column by column.
static func _is_before(first: Vector2i, second: Vector2i) -> bool:
	return first.y < second.y or (first.y == second.y and first.x < second.x)


## Gathers [param cells] into rectangles: runs along each row, joined with the same run in
## the rows below. The same cells always give the same rectangles.
static func _rectangles(cells: Array[Vector2i]) -> Array[Rect2i]:
	cells.sort_custom(_is_before)
	var rects: Array[Rect2i] = []
	# The rectangles that reach the row above, by where they start: they can grow down.
	var growing: Dictionary[Vector2i, int] = {}
	var index: int = 0
	while index < cells.size():
		var start: Vector2i = cells[index]
		var length: int = 1
		while (
			index + length < cells.size() and cells[index + length] == start + Vector2i(length, 0)
		):
			length += 1
		index += length
		var above := Vector2i(start.x, start.y - 1)
		if growing.has(above) and rects[growing[above]].size.x == length:
			var rect_index: int = growing[above]
			rects[rect_index].size.y += 1
			growing.erase(above)
			growing[start] = rect_index
		else:
			growing[start] = rects.size()
			rects.append(Rect2i(start, Vector2i(length, 1)))
	return rects


## Fills [member level] from parsed JSON. Returns why it cannot, or an empty string.
func _read_level(data: Variant) -> String:
	if data is not Dictionary:
		return "A level is a JSON object."
	var source: Dictionary = data
	if _has_unknown_key(source, _LEVEL_KEYS):
		return "A level holds only %s." % ", ".join(_LEVEL_KEYS)
	if _whole(source.get("version")) != VERSION:
		return "Only version %d is understood." % VERSION
	level = LevelData.new()
	var error_text: String = _read_settings(source)
	if error_text.is_empty():
		error_text = _read_layers(source.get("layers"))
	if error_text.is_empty():
		error_text = _read_ground(source.get("ground", []))
	if error_text.is_empty():
		error_text = _read_ramps(source.get("ramps", []))
	return error_text


func _read_settings(source: Dictionary) -> String:
	var name: Variant = source.get("name", "")
	if name is not String:
		return "name is a text."
	level.name = name
	if level.name.length() > MAX_NAME_LENGTH:
		return "name has at most %d characters." % MAX_NAME_LENGTH
	var biome: Variant = source.get("biome", "")
	if biome is not String:
		return "biome is the id of a biome."
	var biome_id: String = biome
	if not (biome_id.is_empty() or _is_id(biome_id)):
		return "biome is the id of a biome."
	level.biome = StringName(biome_id)
	var depth: int = _whole(source.get("ground_depth", level.ground_depth))
	if depth < 0 or depth > MAX_GROUND_DEPTH:
		return "ground_depth is a whole number from 0 to %d." % MAX_GROUND_DEPTH
	level.ground_depth = depth
	return ""


func _read_layers(data: Variant) -> String:
	if data is not Array:
		return "layers is a list of 1 to %d layers." % MAX_LAYERS
	var layers: Array = data
	if layers.is_empty() or layers.size() > MAX_LAYERS:
		return "layers is a list of 1 to %d layers." % MAX_LAYERS
	level.layers.clear()
	for entry: Variant in layers:
		var source: Dictionary = entry if entry is Dictionary else {}
		if source.get("tiles") is not Array or _has_unknown_key(source, _LAYER_KEYS):
			return "Layer %d: a layer is an object with a list of tiles." % level.layers.size()
		var layer := LevelLayer.new()
		level.layers.append(layer)
		var tiles: Array = source["tiles"]
		_tile_count += tiles.size()
		if _tile_count > MAX_TILES:
			return "A level has at most %d tiles." % MAX_TILES
		for tile: Variant in tiles:
			var error_text: String = _read_tile(tile, layer)
			if not error_text.is_empty():
				return "Layer %d: %s" % [level.layers.size() - 1, error_text]
	return ""


func _read_tile(data: Variant, layer: LevelLayer) -> String:
	var source: Dictionary = data if data is Dictionary else {}
	if _has_unknown_key(source, _TILE_KEYS):
		return "a tile holds only %s." % ", ".join(_TILE_KEYS)
	var x: int = _whole(source.get("x"))
	var y: int = _whole(source.get("y"))
	var cell := Vector2i(x, y)
	if not _is_on_the_grid(x) or not _is_on_the_grid(y):
		return (
			"a tile is an object whose x and y are whole numbers within %d of 0." % MAX_COORDINATE
		)
	if layer.tiles.has(cell):
		return "two tiles are placed on %s." % cell
	return _read_tile_at(cell, source, layer)


func _read_tile_at(cell: Vector2i, source: Dictionary, layer: LevelLayer) -> String:
	var id: Variant = source.get("tile")
	var tile_id: String = id if id is String else ""
	if not _is_id(tile_id):
		return "tile at %s is the id of a tile." % cell
	var turns: int = _whole(source.get("rot", 0))
	if turns < 0 or turns >= GridSide.TURNS:
		return "rot at %s is 0, 1, 2 or 3." % cell
	var sides: int = _read_walls(source.get("walls", []))
	if sides < 0:
		return "walls at %s is a list of north, east, south or west." % cell
	layer.tiles[cell] = LevelTile.new(StringName(tile_id), turns, sides)
	return ""


## Returns the sides named in [param data], or -1 when it is not a list of sides.
func _read_walls(data: Variant) -> int:
	if data is not Array:
		return -1
	var names: Array = data
	var sides: int = 0
	for entry: Variant in names:
		if entry is not String:
			return -1
		var side_name: String = entry
		var side: int = GridSide.from_name(side_name)
		if side == 0:
			return -1
		sides |= side
	return sides


func _read_ground(data: Variant) -> String:
	if data is not Array:
		return "ground is a list of rectangles."
	var areas: Array = data
	var open_cells: int = 0
	for entry: Variant in areas:
		var source: Dictionary = entry if entry is Dictionary else {}
		if _has_unknown_key(source, _GROUND_KEYS) or source.get("mode") != GROUND_NONE:
			return (
				'a ground rectangle holds a rect and a mode; the only ground mode to list is "%s".'
				% GROUND_NONE
			)
		var rect: Array = source["rect"] if source.get("rect") is Array else []
		if rect.size() != 4:
			return "a ground rect is [x0, y0, x1, y1]."
		var corners: Array[int] = []
		for corner: Variant in rect:
			corners.append(_whole(corner))
			if not _is_on_the_grid(corners[-1]):
				return "a ground rect holds whole numbers within %d of 0." % MAX_COORDINATE
		var area := Rect2i(corners[0], corners[1], 0, 0).expand(Vector2i(corners[2], corners[3]))
		open_cells += (area.size.x + 1) * (area.size.y + 1)
		if open_cells > MAX_OPEN_CELLS:
			return "ground leaves at most %d cells open." % MAX_OPEN_CELLS
		for x: int in range(area.position.x, area.end.x + 1):
			for y: int in range(area.position.y, area.end.y + 1):
				level.set_ground(Vector2i(x, y), false)
	return ""


func _read_ramps(data: Variant) -> String:
	var ramps: Array = data if data is Array else []
	if data is not Array or ramps.size() > MAX_RAMPS:
		return "ramps is a list of at most %d ramps." % MAX_RAMPS
	for entry: Variant in ramps:
		var source: Dictionary = entry if entry is Dictionary else {}
		var error_text: String = _read_ramp(source)
		if not error_text.is_empty():
			return "Ramp %d: %s" % [level.ramps.size(), error_text]
	return ""


## Adds the ramp written as [param source] to the level. Returns what is wrong with it, or
## nothing.
func _read_ramp(source: Dictionary) -> String:
	if source.is_empty() or _has_unknown_key(source, _RAMP_KEYS):
		return "a ramp holds %s." % ", ".join(_RAMP_KEYS)
	var from: LevelRampEnd = _read_ramp_end(source.get("from"))
	var to: LevelRampEnd = _read_ramp_end(source.get("to"))
	var ramp := LevelRamp.new(from, to)
	if from == null or to == null:
		return (
			(
				"an end holds a layer of the level, a rect [x0, y0, x1, y1] of at most"
				+ " %d tiles a side, and a side."
			)
			% MAX_RAMP_SIDE
		)
	if not ramp.fits(level.layers.size()):
		return "its two ends are at most %d tiles apart." % MAX_RAMP_REACH
	ramp.curve = _fraction(source.get("curve", ramp.curve), 0.0, LevelRamp.MAX_CURVE)
	ramp.slope = _fraction(source.get("slope", ramp.slope), 0.0, 1.0)
	ramp.width = _fraction(source.get("width", ramp.width), LevelRamp.MIN_WIDTH, ramp.widest())
	if is_nan(ramp.curve) or is_nan(ramp.slope) or is_nan(ramp.width):
		return (
			(
				"curve is from 0 to %s, slope from 0 to 1, and width from %s tiles to"
				+ " the length of the ramp's longer side."
			)
			% [LevelRamp.MAX_CURVE, LevelRamp.MIN_WIDTH]
		)
	# To the steps a ramp is kept in: what is written back is what was read.
	ramp.tidy()
	level.ramps.append(ramp)
	return ""


## Returns the end of a ramp written as [param data], or null when it is not one.
func _read_ramp_end(data: Variant) -> LevelRampEnd:
	var source: Dictionary = data if data is Dictionary else {}
	if source.is_empty() or _has_unknown_key(source, _RAMP_END_KEYS):
		return null
	var layer: int = _whole(source.get("layer"))
	var side_name: String = source["side"] if source.get("side") is String else ""
	var side: int = GridSide.from_name(side_name)
	var rect: Array = source["rect"] if source.get("rect") is Array else []
	if layer < 0 or layer >= level.layers.size() or side == 0 or rect.size() != 4:
		return null
	var corners: Array[int] = []
	for corner: Variant in rect:
		corners.append(_whole(corner))
		if not _is_on_the_grid(corners[-1]):
			return null
	# Two corners, either way round, as a ground rect is read.
	var area := Rect2i(corners[0], corners[1], 0, 0).expand(Vector2i(corners[2], corners[3]))
	area.size += Vector2i.ONE
	if area.size.x > MAX_RAMP_SIDE or area.size.y > MAX_RAMP_SIDE:
		return null
	return LevelRampEnd.new(layer, area, side)


## Returns [param value] as a number from [param lowest] to [param highest], or NAN.
func _fraction(value: Variant, lowest: float, highest: float) -> float:
	if value is not float and value is not int:
		return NAN
	var number: float = value
	if is_nan(number) or number < lowest - _NUMBER_SLACK or number > highest + _NUMBER_SLACK:
		return NAN
	return clampf(number, lowest, highest)


## Returns [param value] as a whole number, or [constant _NOT_WHOLE]. JSON has one kind of
## number: a whole one arrives as a float.
func _whole(value: Variant) -> int:
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var number: float = value
		# A number far out is refused before it is rounded: it would not fit a whole one.
		if absf(number) <= _LARGEST_WHOLE and number == roundf(number):
			return roundi(number)
	return _NOT_WHOLE


func _is_on_the_grid(coordinate: int) -> bool:
	return coordinate >= -MAX_COORDINATE and coordinate <= MAX_COORDINATE


func _has_unknown_key(source: Dictionary, known: Array[String]) -> bool:
	for key: Variant in source:
		if key is not String or not known.has(key):
			return true
	return false


func _is_id(value: String) -> bool:
	if value.length() > MAX_NAME_LENGTH:
		return false
	var pattern := RegEx.create_from_string(_ID_PATTERN)
	return pattern.search(value) != null
