class_name LevelEditorRampTool
extends LevelEditorTool
## The Ramp tool, for the fixed ramps of the tileset: a drag from a tile, in the direction of
## the climb, places the picked ramp on the next cell, rising that way. The ramp stands on
## the active layer and reaches the layer its rise says. The tool does not look for a tile
## where the drag starts, or for one to arrive on at the top. Shift and a click on a ramp
## remove it.

## The ramp the tool places.
var ramp_id: StringName
## Whether a ramp is placed with a wall along each of its long sides.
var has_walls: bool = true

var _from: Vector2i
var _picker: BoxContainer


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	var ramps: Array[CourseTile] = ramps_of(session.tileset)
	if not ramps.is_empty():
		ramp_id = ramps[0].id


## The ramps of [param tileset], in its order.
static func ramps_of(tileset: CourseTileset) -> Array[CourseTile]:
	var ramps: Array[CourseTile] = []
	for tile: CourseTile in tileset.tiles:
		if tile.kind == CourseTile.Kind.RAMP:
			ramps.append(tile)
	return ramps


## The way a drag from [param from] to [param to] points, as one step on the grid along the
## axis it moved most on, or zero when it stayed on its cell.
static func direction_of(from: Vector2i, to: Vector2i) -> Vector2i:
	var moved: Vector2i = to - from
	if moved == Vector2i.ZERO:
		return Vector2i.ZERO
	if absi(moved.x) >= absi(moved.y):
		return Vector2i(signi(moved.x), 0)
	return Vector2i(0, signi(moved.y))


## The quarter turns that make a ramp climb towards [param direction], one step on the
## grid: a ramp that is not turned climbs to the east.
static func turns_towards(direction: Vector2i) -> int:
	match direction:
		Vector2i.DOWN:
			return 1
		Vector2i.LEFT:
			return 2
		Vector2i.UP:
			return 3
		_:
			return 0


## The cell a ramp of [param layer] that covers [param cell] is placed on, or null when no
## ramp covers it.
static func ramp_at(
	level: LevelData, tileset: CourseTileset, layer: int, cell: Vector2i
) -> Variant:
	if layer < 0 or layer >= level.layers.size():
		return null
	var tiles: Dictionary[Vector2i, LevelTile] = level.layers[layer].tiles
	for placed_on: Vector2i in tiles:
		var tile: CourseTile = tileset.find(tiles[placed_on].tile)
		if tile == null or tile.kind != CourseTile.Kind.RAMP:
			continue
		for step: Vector2i in tile.cells_at(tiles[placed_on].turns):
			if placed_on + step == cell:
				return placed_on
	return null


func get_label() -> String:
	return "Ramp"


func get_hint() -> String:
	return "Drag from a tile, the way the ramp climbs. Shift: remove a ramp."


func press(point: Vector2, is_alternate: bool) -> void:
	if is_alternate:
		var found: Variant = ramp_at(
			session.level, session.tileset, session.active_layer, cell_of(point)
		)
		if found is Vector2i:
			var placed_on: Vector2i = found
			var edit: LevelEdit = session.begin("Remove ramp")
			edit.set_tile(session.active_layer, placed_on, null)
			session.commit(edit)
		return
	_from = cell_of(point)
	_edit = session.begin("Place ramp")


func drag(point: Vector2, _is_alternate: bool) -> void:
	var direction: Vector2i = direction_of(_from, cell_of(point))
	if _edit == null or _is_same_step(direction, false):
		return
	var tile: CourseTile = session.tileset.find(ramp_id)
	var layer: int = session.active_layer
	_edit.batch(
		func() -> void:
			_edit.reset()
			if direction == Vector2i.ZERO or tile == null:
				return
			var turns: int = turns_towards(direction)
			var walls: int = tile.wall_sides_at(turns) if has_walls else 0
			_edit.set_tile(layer, _from + direction, LevelTile.new(ramp_id, turns, walls))
	)


func add_options(host: Control) -> void:
	_picker = LevelEditorWidgets.box(true, 4)
	_picker.name = &"Ramps"
	var group := ButtonGroup.new()
	for tile: CourseTile in ramps_of(session.tileset):
		var button: Button = LevelEditorWidgets.toggle(tile.display_name, tile.description, true)
		button.name = String(tile.id)
		button.button_group = group
		button.set_pressed_no_signal(tile.id == ramp_id)
		button.pressed.connect(func() -> void: ramp_id = tile.id)
		_picker.add_child(button)
	host.add_child(_picker)
	var walls: Button = LevelEditorWidgets.toggle(
		"Walls", "Place the ramp with a wall on each side"
	)
	walls.name = &"Walls"
	walls.button_pressed = has_walls
	walls.toggled.connect(func(is_on: bool) -> void: has_walls = is_on)
	host.add_child(walls)
