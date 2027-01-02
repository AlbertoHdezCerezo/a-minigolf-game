class_name HoleData
extends RefCounted
## A hole as data: layers of tiles on the grid, the flexible ramps between them, where the
## ground under them is left out, how deep the ground goes, and the hole's name and biome. One
## layer is one height step: a tile on layer 3 has its floor three steps up. Its
## [member store] saves it; the hole builder turns it into a model.

## Where holes are kept on the disk.
static var store := HoleStore.new()
## How a copy gets what is not simply duplicated: a layer of its own for each layer, and the
## same ramps in a list of its own, as a ramp is never changed.
static var copied_by: Dictionary[StringName, Callable] = {
	&"layers":
	func(hole: HoleData) -> Array[HoleLayer]:
		var copies: Array[HoleLayer] = []
		for layer: HoleLayer in hole.layers:
			copies.append(layer.copy())
		return copies,
	&"ramps": func(hole: HoleData) -> Array[HoleRamp]: return hole.ramps.duplicate(),
}

## The name people read.
var name: String = ""
## The id of the biome the hole is shown in.
var biome: StringName = &""
## How far the ground goes down below the lowest tile, in height steps.
var ground_depth: int = 16
## The layers, from the lowest up. A layer's index is its height in steps.
var layers: Array[HoleLayer] = [HoleLayer.new()]
## The cells (x, z) with no ground under their tiles: they float, as bridges do. Every other
## cell stands on solid ground.
var open_ground: Dictionary[Vector2i, bool] = {}
## The flexible ramps, in the order they were made.
var ramps: Array[HoleRamp] = []


## Returns the tile placed on [param cell] of [param layer], or null.
func tile_at(layer: int, cell: Vector2i) -> HoleTile:
	if layer < 0 or layer >= layers.size():
		return null
	return layers[layer].tiles.get(cell)


## Places [param tile] on [param cell] of [param layer], in place of what was there. A null
## tile clears the cell, and an empty cell of a full hole stays empty. A layer the hole
## does not have is an error.
func set_tile(layer: int, cell: Vector2i, tile: HoleTile) -> void:
	if layer < 0 or layer >= layers.size():
		push_error("HoleData: there is no layer %d." % layer)
		return
	if tile == null:
		layers[layer].tiles.erase(cell)
	elif layers[layer].tiles.has(cell) or _tile_count() < HoleFormat.MAX_TILES:
		layers[layer].tiles[cell] = tile


## Leaves the tile on [param cell] of [param layer] with [param walls] and no others, as
## GridSide flags. An empty cell stays empty.
func set_walls(layer: int, cell: Vector2i, walls: int) -> void:
	var placed: HoleTile = tile_at(layer, cell)
	if placed != null:
		set_tile(layer, cell, HoleTile.new(placed.tile, placed.turns, walls))


## Whether the tiles on [param cell] stand on solid ground.
func has_ground(cell: Vector2i) -> bool:
	return not open_ground.has(cell)


## Puts solid ground under [param cell], or leaves it out.
func set_ground(cell: Vector2i, is_solid: bool) -> void:
	if is_solid:
		open_ground.erase(cell)
	else:
		open_ground[cell] = true


## Adds [param ramp] after the others. A full hole takes no more.
func add_ramp(ramp: HoleRamp) -> void:
	if ramps.size() < HoleFormat.MAX_RAMPS:
		ramps.append(ramp)


## Adds an empty layer at [param index]: 0 is under every other layer, the number of layers
## is on top. The layers from there up stand one step higher. A full hole takes no more.
func add_layer(index: int) -> void:
	if layers.size() < HoleFormat.MAX_LAYERS:
		var before: Array[HoleLayer] = layers.duplicate()
		layers.insert(clampi(index, 0, layers.size()), HoleLayer.new())
		_keep_ramps_on(before)


## Removes the layer at [param index] with its tiles and the ramps that join them. The last
## layer of a hole stays.
func remove_layer(index: int) -> void:
	if layers.size() > 1 and _has_layer(index):
		var before: Array[HoleLayer] = layers.duplicate()
		layers.remove_at(index)
		_keep_ramps_on(before)


## Moves the layer at [param from] to [param to] with its tiles. The layers between them
## shift by one.
func move_layer(from: int, to: int) -> void:
	if _has_layer(from) and _has_layer(to):
		var before: Array[HoleLayer] = layers.duplicate()
		var moved: HoleLayer = layers.pop_at(from)
		layers.insert(to, moved)
		_keep_ramps_on(before)


## Slides every tile, every ramp and the cells without ground [param by] cells.
func move(by: Vector2i) -> void:
	for layer: HoleLayer in layers:
		var tiles: Dictionary[Vector2i, HoleTile] = {}
		for cell: Vector2i in layer.tiles:
			tiles[cell + by] = layer.tiles[cell]
		layer.tiles = tiles
	var open_cells: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in open_ground:
		open_cells[cell + by] = true
	open_ground = open_cells
	for index: int in ramps.size():
		var ramp: HoleRamp = ramps[index]
		ramps[index] = ramp.moved(ramp.from.layer, ramp.to.layer, by)


## Returns a hole of its own that says the same.
func copy() -> HoleData:
	return Duplicator.duplicate_of(self)


## Makes this hole say the same as [param other], and share nothing that changes with it.
func copy_from(other: HoleData) -> void:
	Duplicator.copy_onto(self, other)


## Returns a short text that changes when the tiles, the ramps or the ground do. Its name and
## its biome do not count: a place in the hole stays the same place under another.
## The shape of a tile and the size of the ball are not in it, so a change to those goes unseen.
func fingerprint() -> String:
	var plain: HoleData = copy()
	plain.name = ""
	plain.biome = &""
	return store.format.to_text(plain).md5_text()


## Whether [param other] says the same as this hole.
func equals(other: HoleData) -> bool:
	return (
		name == other.name
		and biome == other.biome
		and ground_depth == other.ground_depth
		and open_ground == other.open_ground
		and layers.size() == other.layers.size()
		and range(layers.size()).all(
			func(index: int) -> bool: return layers[index].equals(other.layers[index])
		)
		and ramps.size() == other.ramps.size()
		and range(ramps.size()).all(
			func(index: int) -> bool: return ramps[index].equals(other.ramps[index])
		)
	)


## Keeps each ramp on the tiles it joins, now that the layers are not in the order they were
## in [param before]. A ramp that joined a layer that is gone goes with it.
func _keep_ramps_on(before: Array[HoleLayer]) -> void:
	var kept: Array[HoleRamp] = []
	for ramp: HoleRamp in ramps:
		var from: int = layers.find(before[ramp.from.layer])
		var to: int = layers.find(before[ramp.to.layer])
		if from >= 0 and to >= 0:
			kept.append(ramp.moved(from, to, Vector2i.ZERO))
	ramps = kept


func _tile_count() -> int:
	var count: int = 0
	for layer: HoleLayer in layers:
		count += layer.tiles.size()
	return count


func _has_layer(index: int) -> bool:
	return index >= 0 and index < layers.size()
