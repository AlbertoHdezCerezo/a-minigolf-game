class_name HoleFormat
extends JsonFormat
## The format of a hole file: one readable JSON text, one tile and one ramp per line so changes
## stay small. What a ramp holds is [HoleRampFormat]'s business. Reading checks every field and
## its limits, because a hole file is written by people, by agents and by the editor at runtime:
## a text that does not pass is refused whole, with a message. It knows nothing of the disk:
## [HoleStore] loads and saves.
##
## [codeblock]
## var parsed: Parsed = HoleFormat.new().parse(text)
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1
## The most layers a hole may have.
const MAX_LAYERS: int = 32
## The most tiles a hole may have.
const MAX_TILES: int = 4096
## The furthest a cell may be from the origin, in cells.
const MAX_COORDINATE: int = 512
## The deepest the ground may go, in height steps.
const MAX_GROUND_DEPTH: int = 64
## The most cells a hole may leave without ground.
const MAX_OPEN_CELLS: int = 4096
## The most flexible ramps a hole may have.
const MAX_RAMPS: int = 64

## The ground mode of a rectangle with no ground under its tiles.
const _GROUND_NONE: String = "none"
const _HOLE_KEYS: Array[String] = [
	"version", "name", "biome", "ground_depth", "layers", "ground", "ramps"
]
const _LAYER_KEYS: Array[String] = ["tiles"]
const _TILE_KEYS: Array[String] = ["x", "y", "tile", "rot", "walls"]
const _GROUND_KEYS: Array[String] = ["rect", "mode"]

var _ramp_format := HoleRampFormat.new()


## Returns a hole as the text of its file: tiles sorted by row then column, one per
## line, the cells without ground gathered into rectangles, and the ramps if it has any.
func _to_text(value: Variant) -> String:
	if value is not HoleData:
		return ""
	var hole: HoleData = value
	var lines := PackedStringArray()
	lines.append("{")
	lines.append('\t"version": %d,' % VERSION)
	lines.append('\t"name": %s,' % JSON.stringify(hole.name))
	lines.append('\t"biome": %s,' % JSON.stringify(String(hole.biome)))
	lines.append('\t"ground_depth": %d,' % hole.ground_depth)
	lines.append('\t"layers": [')
	for index: int in hole.layers.size():
		var is_last: bool = index == hole.layers.size() - 1
		lines.append_array(_layer_lines(hole.layers[index], is_last))
	lines.append("\t],")
	lines.append('\t"ground": [')
	var rects: Array[Rect2i] = _rectangles(hole.open_ground.keys())
	for index: int in rects.size():
		var rect: Rect2i = rects[index]
		var corners: Array[int] = [rect.position.x, rect.position.y, rect.end.x - 1, rect.end.y - 1]
		var comma: String = "" if index == rects.size() - 1 else ","
		lines.append('\t\t{ "rect": %s, "mode": "%s" }%s' % [corners, _GROUND_NONE, comma])
	if not hole.ramps.is_empty():
		lines.append("\t],")
		lines.append('\t"ramps": [')
		lines.append("\t\t" + ",\n\t\t".join(hole.ramps.map(_ramp_format.to_text)))
	lines.append("\t]")
	lines.append("}")
	return "\n".join(lines) + "\n"


static func _layer_lines(layer: HoleLayer, is_last: bool) -> PackedStringArray:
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
		var tile: HoleTile = layer.tiles[cell]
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


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _HOLE_KEYS):
		return Parsed.refused("A hole holds only %s." % ", ".join(_HOLE_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var hole := HoleData.new()
	var reason: String = _read_settings(source, hole)
	if reason.is_empty():
		reason = _read_layers(source.get("layers"), hole)
	if reason.is_empty():
		reason = _read_ground(source.get("ground", []), hole)
	if reason.is_empty():
		reason = _read_ramps(source.get("ramps", []), hole)
	return Parsed.of(hole) if reason.is_empty() else Parsed.refused(reason)


func _read_settings(source: Dictionary, hole: HoleData) -> String:
	var name: Variant = source.get("name", "")
	if name is not String:
		return "name is a text."
	hole.name = name
	if hole.name.length() > MAX_NAME_LENGTH:
		return "name has at most %d characters." % MAX_NAME_LENGTH
	var biome: Variant = source.get("biome", "")
	if biome is not String:
		return "biome is the id of a biome."
	var biome_id: String = biome
	if not (biome_id.is_empty() or StorageId.is_valid(biome_id)):
		return "biome is the id of a biome."
	hole.biome = StringName(biome_id)
	var depth: int = _whole(source.get("ground_depth", hole.ground_depth))
	if depth < 0 or depth > MAX_GROUND_DEPTH:
		return "ground_depth is a whole number from 0 to %d." % MAX_GROUND_DEPTH
	hole.ground_depth = depth
	return ""


func _read_layers(data: Variant, hole: HoleData) -> String:
	if data is not Array:
		return "layers is a list of 1 to %d layers." % MAX_LAYERS
	var layers: Array = data
	if layers.is_empty() or layers.size() > MAX_LAYERS:
		return "layers is a list of 1 to %d layers." % MAX_LAYERS
	hole.layers.clear()
	var tile_count: int = 0
	for entry: Variant in layers:
		var source: Dictionary = entry if entry is Dictionary else {}
		if source.get("tiles") is not Array or _has_unknown_key(source, _LAYER_KEYS):
			return "Layer %d: a layer is an object with a list of tiles." % hole.layers.size()
		var layer := HoleLayer.new()
		hole.layers.append(layer)
		var tiles: Array = source["tiles"]
		tile_count += tiles.size()
		if tile_count > MAX_TILES:
			return "A hole has at most %d tiles." % MAX_TILES
		for tile: Variant in tiles:
			var error_text: String = _read_tile(tile, layer)
			if not error_text.is_empty():
				return "Layer %d: %s" % [hole.layers.size() - 1, error_text]
	return ""


func _read_tile(data: Variant, layer: HoleLayer) -> String:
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


func _read_tile_at(cell: Vector2i, source: Dictionary, layer: HoleLayer) -> String:
	var id: Variant = source.get("tile")
	var tile_id: String = id if id is String else ""
	if not StorageId.is_valid(tile_id):
		return "tile at %s is the id of a tile." % cell
	var turns: int = _whole(source.get("rot", 0))
	if turns < 0 or turns >= GridSide.TURNS:
		return "rot at %s is 0, 1, 2 or 3." % cell
	var sides: int = _read_walls(source.get("walls", []))
	if sides < 0:
		return "walls at %s is a list of north, east, south or west." % cell
	layer.tiles[cell] = HoleTile.new(StringName(tile_id), turns, sides)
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


func _read_ground(data: Variant, hole: HoleData) -> String:
	if data is not Array:
		return "ground is a list of rectangles."
	var areas: Array = data
	var open_cells: int = 0
	for entry: Variant in areas:
		var source: Dictionary = entry if entry is Dictionary else {}
		var mode: Variant = source.get("mode")
		if _has_unknown_key(source, _GROUND_KEYS) or mode is not String or mode != _GROUND_NONE:
			return (
				'a ground rectangle holds a rect and a mode; the only ground mode to list is "%s".'
				% _GROUND_NONE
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
				hole.set_ground(Vector2i(x, y), false)
	return ""


func _read_ramps(data: Variant, hole: HoleData) -> String:
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_RAMPS:
		return "ramps is a list of at most %d ramps." % MAX_RAMPS
	for entry: Variant in entries:
		var parsed: Parsed = _ramp_format.ramp_of(entry)
		if parsed.value == null:
			return "Ramp %d: %s" % [hole.ramps.size(), parsed.error]
		var ramp: HoleRamp = parsed.value
		if maxi(ramp.from.layer, ramp.to.layer) >= hole.layers.size():
			return "Ramp %d: it joins a layer the hole does not have." % hole.ramps.size()
		for end: HoleRampEnd in [ramp.from, ramp.to]:
			var last: Vector2i = end.cells.end - Vector2i.ONE
			for corner: Vector2i in [end.cells.position, last]:
				if not _is_on_the_grid(corner.x) or not _is_on_the_grid(corner.y):
					return (
						"Ramp %d: its rects are within %d of 0."
						% [hole.ramps.size(), MAX_COORDINATE]
					)
		hole.ramps.append(ramp)
	return ""


func _is_on_the_grid(coordinate: int) -> bool:
	return coordinate >= -MAX_COORDINATE and coordinate <= MAX_COORDINATE
