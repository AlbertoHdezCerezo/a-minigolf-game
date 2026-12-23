class_name LevelEdit
extends RefCounted
## One change to a level that can be undone: the one path every edit takes, whether it comes
## from a tool of the editor, the keyboard or a text command. An edit changes the level as it
## is told to, and remembers what each thing it touched was before and is now, so it can be
## taken back and done again. A gesture that changes many things, a drag of the pencil for one,
## is one edit: it undoes as one step.
##
## [codeblock]
## var edit := LevelEdit.new(level, "Place tiles")
## edit.set_tile(0, Vector2i(2, 1), LevelTile.new(&"floor"))
## edit.set_ground(Vector2i(2, 1), false)
## history.push(edit)      # nothing is kept when the edit changed nothing
## [/codeblock]

## The edit changed the level: once for each thing it is told, or once for all that
## [method batch] is told, and when it is taken back or done again.
signal changed

## What a level can hold: the same limit its file has.
const MAX_LAYERS: int = LevelFile.MAX_LAYERS

const _NAME: StringName = &"name"
const _BIOME: StringName = &"biome"
const _GROUND_DEPTH: StringName = &"ground_depth"

## What the edit does, in a few words, for the undo button.
var label: String

var _level: LevelData
# The tiles touched, by layer and by cell, as they were and as they are; null is an empty
# cell. They are kept by layer, not by its number: layers can change places in the same edit.
var _tiles_before: Dictionary[LevelLayer, Dictionary] = {}
var _tiles_after: Dictionary[LevelLayer, Dictionary] = {}
var _ground_before: Dictionary[Vector2i, bool] = {}
var _ground_after: Dictionary[Vector2i, bool] = {}
var _settings_before: Dictionary[StringName, Variant] = {}
var _settings_after: Dictionary[StringName, Variant] = {}
var _layers_before: Array[LevelLayer] = []
var _layers_after: Array[LevelLayer] = []
var _has_layer_change: bool = false
var _ramps_before: Array[LevelRamp] = []
var _ramps_after: Array[LevelRamp] = []
var _has_ramp_change: bool = false
# While a batch is being made the changes are counted, not announced.
var _is_batching: bool = false
var _batched: int = 0


func _init(level: LevelData, what: String = "") -> void:
	_level = level
	label = what


## Places [param tile] on [param cell] of [param layer], in place of what was there. A null
## tile clears the cell.
func set_tile(layer: int, cell: Vector2i, tile: LevelTile) -> void:
	if layer < 0 or layer >= _level.layers.size():
		push_error("LevelEdit: there is no layer %d." % layer)
		return
	var target: LevelLayer = _level.layers[layer]
	if not _tiles_before.has(target):
		_tiles_before[target] = {}
		_tiles_after[target] = {}
	var before: Dictionary = _tiles_before[target]
	if not before.has(cell):
		before[cell] = target.tiles.get(cell)
	var placed: LevelTile = tile.duplicate() if tile != null else null
	_write_tile(target, cell, placed)
	_tiles_after[target][cell] = placed.duplicate() if placed != null else null
	_announce()


## Switches the walls of the tile on [param cell] of [param layer] to [param walls], sides of
## the world as GridSide flags. An empty cell stays empty.
func set_walls(layer: int, cell: Vector2i, walls: int) -> void:
	var tile: LevelTile = _level.tile_at(layer, cell)
	if tile != null:
		set_tile(layer, cell, LevelTile.new(tile.tile, tile.turns, walls))


## Puts solid ground under [param cell], or leaves it out.
func set_ground(cell: Vector2i, is_solid: bool) -> void:
	if not _ground_before.has(cell):
		_ground_before[cell] = _level.has_ground(cell)
	_level.set_ground(cell, is_solid)
	_ground_after[cell] = is_solid
	_announce()


## Renames the level.
func set_name(text: String) -> void:
	_set_setting(_NAME, text)


## Shows the level in the biome [param id].
func set_biome(id: StringName) -> void:
	_set_setting(_BIOME, id)


## Sets how far the ground goes down below the lowest tile, in height steps.
func set_ground_depth(steps: int) -> void:
	_set_setting(_GROUND_DEPTH, clampi(steps, 0, LevelFile.MAX_GROUND_DEPTH))


## Adds an empty layer at [param index]: 0 is under every other layer, the number of layers
## is on top. Every layer from there up stands one step higher, with the ramps that join it.
## A full level takes no more.
func add_layer(index: int) -> void:
	if _level.layers.size() >= MAX_LAYERS:
		return
	_remember_layers()
	var before: Array[LevelLayer] = _level.layers.duplicate()
	_level.layers.insert(clampi(index, 0, _level.layers.size()), LevelLayer.new())
	_follow_layers(before)
	_layers_changed()


## Removes the layer at [param index] with its tiles and the ramps that join them. The last
## layer of a level stays.
func remove_layer(index: int) -> void:
	if _level.layers.size() <= 1 or index < 0 or index >= _level.layers.size():
		return
	_remember_layers()
	var before: Array[LevelLayer] = _level.layers.duplicate()
	_level.layers.remove_at(index)
	_follow_layers(before)
	_layers_changed()


## Moves the layer at [param from] to [param to], with its tiles: the layers between them
## shift by one.
func move_layer(from: int, to: int) -> void:
	var count: int = _level.layers.size()
	if from < 0 or from >= count or to < 0 or to >= count or from == to:
		return
	_remember_layers()
	var before: Array[LevelLayer] = _level.layers.duplicate()
	var moved: LevelLayer = _level.layers.pop_at(from)
	_level.layers.insert(to, moved)
	_follow_layers(before)
	_layers_changed()


## Adds [param ramp] to the level. A full level takes no more, and a ramp the level cannot
## hold (see [method LevelRamp.fits]) is an error.
func add_ramp(ramp: LevelRamp) -> void:
	if _level.ramps.size() >= LevelFile.MAX_RAMPS:
		return
	if not ramp.fits(_level.layers.size()):
		push_error("LevelEdit: the level cannot hold that ramp.")
		return
	_remember_ramps()
	var added: LevelRamp = ramp.duplicate()
	added.tidy()
	_level.ramps.append(added)
	_ramps_changed()


## Puts [param ramp] in the place of the ramp at [param index]: the same ramp, tuned or
## joined another way.
func set_ramp(index: int, ramp: LevelRamp) -> void:
	if index < 0 or index >= _level.ramps.size():
		return
	if not ramp.fits(_level.layers.size()):
		push_error("LevelEdit: the level cannot hold that ramp.")
		return
	var changed_ramp: LevelRamp = ramp.duplicate()
	changed_ramp.tidy()
	if changed_ramp.equals(_level.ramps[index]):
		return
	_remember_ramps()
	_level.ramps[index] = changed_ramp
	_ramps_changed()


## Removes the ramp at [param index].
func remove_ramp(index: int) -> void:
	if index < 0 or index >= _level.ramps.size():
		return
	_remember_ramps()
	_level.ramps.remove_at(index)
	_ramps_changed()


## Slides every ramp [param by] cells, as the tiles it joins are slid.
func slide_ramps(by: Vector2i) -> void:
	if by == Vector2i.ZERO or _level.ramps.is_empty():
		return
	_remember_ramps()
	for index: int in _level.ramps.size():
		var slid: LevelRamp = _level.ramps[index].duplicate()
		slid.from.cells.position += by
		slid.to.cells.position += by
		_level.ramps[index] = slid
	_ramps_changed()


## Makes every change [param change] makes and announces them once, at the end, so a
## rectangle of tiles is one change to whoever listens and not one a tile.
func batch(change: Callable) -> void:
	if _is_batching:
		change.call()
		return
	_is_batching = true
	_batched = 0
	change.call()
	_is_batching = false
	if _batched > 0:
		changed.emit()


## Whether the level is the same after the edit as before it.
func is_empty() -> bool:
	if _has_layer_change and _layers_before != _layers_after:
		return false
	if _has_ramp_change and not _has_same_ramps():
		return false
	for layer: LevelLayer in _tiles_before:
		var before: Dictionary = _tiles_before[layer]
		var after: Dictionary = _tiles_after[layer]
		for cell: Vector2i in before:
			var was: LevelTile = before[cell]
			var now: LevelTile = after[cell]
			if not _is_same_tile(was, now):
				return false
	return _ground_before == _ground_after and _settings_before == _settings_after


## Takes the edit back: everything it touched is as it was before.
func revert() -> void:
	if _has_ramp_change:
		_level.ramps.assign(_ramps_before)
	_restore(_tiles_before, _ground_before, _settings_before, _layers_before)


## Does the edit again after it was taken back.
func apply() -> void:
	if _has_ramp_change:
		_level.ramps.assign(_ramps_after)
	_restore(_tiles_after, _ground_after, _settings_after, _layers_after)


## Takes the edit back and forgets what it changed: it is as new. For a gesture that changes
## its mind while the pointer is still down.
func reset() -> void:
	revert()
	_tiles_before.clear()
	_tiles_after.clear()
	_ground_before.clear()
	_ground_after.clear()
	_settings_before.clear()
	_settings_after.clear()
	_layers_before.clear()
	_layers_after.clear()
	_has_layer_change = false
	_ramps_before.clear()
	_ramps_after.clear()
	_has_ramp_change = false


func _restore(
	tiles: Dictionary[LevelLayer, Dictionary],
	ground: Dictionary[Vector2i, bool],
	settings: Dictionary[StringName, Variant],
	layers: Array[LevelLayer],
) -> void:
	if _has_layer_change:
		_level.layers.assign(layers)
	for layer: LevelLayer in tiles:
		var cells: Dictionary = tiles[layer]
		for cell: Vector2i in cells:
			var tile: LevelTile = cells[cell]
			_write_tile(layer, cell, tile.duplicate() if tile != null else null)
	for cell: Vector2i in ground:
		_level.set_ground(cell, ground[cell])
	for setting: StringName in settings:
		_level.set(setting, settings[setting])
	_announce()


func _announce() -> void:
	if _is_batching:
		_batched += 1
	else:
		changed.emit()


func _write_tile(layer: LevelLayer, cell: Vector2i, tile: LevelTile) -> void:
	if tile == null:
		layer.tiles.erase(cell)
	else:
		layer.tiles[cell] = tile


func _is_same_tile(before: LevelTile, after: LevelTile) -> bool:
	if before == null or after == null:
		return before == after
	return before.equals(after)


func _set_setting(setting: StringName, value: Variant) -> void:
	if not _settings_before.has(setting):
		_settings_before[setting] = _level.get(setting)
	_level.set(setting, value)
	_settings_after[setting] = value
	_announce()


func _remember_layers() -> void:
	if not _has_layer_change:
		_has_layer_change = true
		_layers_before = _level.layers.duplicate()


func _layers_changed() -> void:
	_layers_after = _level.layers.duplicate()
	_announce()


# A ramp is never changed in place: a changed one takes its place, so the lists kept for
# undo stay as they were.
func _remember_ramps() -> void:
	if not _has_ramp_change:
		_has_ramp_change = true
		_ramps_before = _level.ramps.duplicate()


func _ramps_changed() -> void:
	_ramps_after = _level.ramps.duplicate()
	_announce()


func _has_same_ramps() -> bool:
	if _ramps_before.size() != _ramps_after.size():
		return false
	for index: int in _ramps_before.size():
		if not _ramps_before[index].equals(_ramps_after[index]):
			return false
	return true


# Keeps every ramp on the layers it joined, now that the layers are no longer in the order
# of [param before]: an end follows its layer, and a ramp whose layer is gone goes with it.
func _follow_layers(before: Array[LevelLayer]) -> void:
	if _level.ramps.is_empty():
		return
	_remember_ramps()
	var kept: Array[LevelRamp] = []
	for ramp: LevelRamp in _level.ramps:
		var from: int = _level.layers.find(before[ramp.from.layer])
		var to: int = _level.layers.find(before[ramp.to.layer])
		if from < 0 or to < 0:
			continue
		var moved: LevelRamp = ramp.duplicate()
		moved.from.layer = from
		moved.to.layer = to
		kept.append(moved)
	_level.ramps.assign(kept)
	_ramps_after = _level.ramps.duplicate()
