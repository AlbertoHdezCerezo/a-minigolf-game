class_name LevelEditorMoveTool
extends LevelEditorTool
## The Move tool: a drag slides the whole level, every layer and the ground under it, by
## whole cells. With Shift it slides along one axis only. While the tool is picked the
## tiles that fall outside the phone frame are marked and counted, and its option puts the
## level back in the middle of the frame.

# The one axis a drag with Shift slides along, chosen where it first leaves its cell.
var _axis: Vector2i = Vector2i.ZERO


## Slides everything in [param level] by [param by] cells through [param edit]: the tiles of
## every layer, the ramps and the cells without ground.
static func move(edit: LevelEdit, level: LevelData, by: Vector2i) -> void:
	if by == Vector2i.ZERO:
		return
	for layer: int in level.layers.size():
		var tiles: Dictionary[Vector2i, LevelTile] = level.layers[layer].tiles.duplicate()
		for cell: Vector2i in tiles:
			edit.set_tile(layer, cell, null)
		for cell: Vector2i in tiles:
			edit.set_tile(layer, cell + by, tiles[cell])
	edit.slide_ramps(by)
	var open: Array[Vector2i] = level.open_ground.keys()
	for cell: Vector2i in open:
		edit.set_ground(cell, true)
	for cell: Vector2i in open:
		edit.set_ground(cell + by, false)


## How far a drag from [param from] to [param to] slides the level, in cells. With
## [param is_one_axis] only the axis it moved most on counts.
static func slide(from: Vector2i, to: Vector2i, is_one_axis: bool) -> Vector2i:
	var by: Vector2i = to - from
	return by * axis_of(by) if is_one_axis else by


## The axis [param by] moves most along, as (1, 0) or (0, 1), or nothing when it does not
## move.
static func axis_of(by: Vector2i) -> Vector2i:
	if by == Vector2i.ZERO:
		return Vector2i.ZERO
	return Vector2i.RIGHT if absi(by.x) >= absi(by.y) else Vector2i.DOWN


## Every cell [param placed] covers when it stands on [param cell]: one, for a tile
## [param tileset] does not know.
static func covered_cells(
	placed: LevelTile, cell: Vector2i, tileset: CourseTileset
) -> Array[Vector2i]:
	var tile: CourseTile = tileset.find(placed.tile)
	if tile == null:
		return [cell]
	var covered: Array[Vector2i] = []
	for step: Vector2i in tile.cells_at(placed.turns):
		covered.append(cell + step)
	return covered


## How far [param level] has to slide for the middle of its tiles to be on the cell (0, 0),
## the middle of the phone frame. An empty level stays.
static func centre_offset(level: LevelData, tileset: CourseTileset) -> Vector2i:
	var cells: Array[Vector2i] = []
	for layer: LevelLayer in level.layers:
		for cell: Vector2i in layer.tiles:
			cells.append_array(covered_cells(layer.tiles[cell], cell, tileset))
	if cells.is_empty():
		return Vector2i.ZERO
	var low: Vector2i = cells[0]
	var high: Vector2i = cells[0]
	for cell: Vector2i in cells:
		low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
		high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	return -Vector2i((Vector2(low + high) * 0.5).floor())


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	label = "Move"
	icon = LevelEditorIcons.MOVE
	hint = "Move: drag the whole level"
	pointer_shape = Input.CURSOR_MOVE
	are_marks_wrong = true
	mark_note_place = LevelEditorOverlay.NotePlace.BAR


func press(point: Vector2, _is_alternate: bool) -> void:
	_axis = Vector2i.ZERO
	_begin(point, "Move level")


func drag(point: Vector2, is_alternate: bool) -> void:
	var by: Vector2i = slide(_from, cell_of(point), false)
	# The axis is chosen once: a drag near the diagonal does not jump between the two.
	if not is_alternate:
		_axis = Vector2i.ZERO
	elif _axis == Vector2i.ZERO:
		_axis = axis_of(by)
	if is_alternate:
		by *= _axis
	if _edit == null or not _takes_step(by, false):
		return
	_remake(func() -> void: move(_edit, session.level, by))


## Puts the level in the middle of the phone frame, as one step of undo.
func centre() -> void:
	var by: Vector2i = centre_offset(session.level, session.tileset)
	session.make("Centre level", func(edit: LevelEdit) -> void: move(edit, session.level, by))


func marked_cells() -> Array[Vector3i]:
	var outside: Array[Vector3i] = []
	if view == null:
		return outside
	for layer: int in session.level.layers.size():
		var tiles: Dictionary[Vector2i, LevelTile] = session.level.layers[layer].tiles
		for cell: Vector2i in tiles:
			if not _is_in_phone(tiles[cell], cell, layer):
				outside.append(Vector3i(cell.x, cell.y, layer))
	return outside


func get_mark_note(count: int) -> String:
	return "%d %s outside the phone" % [count, "tile is" if count == 1 else "tiles are"]


func add_options(host: Control) -> void:
	var button: LevelEditorButton = LevelEditorWidgets.pill(
		"Centre in phone", "Centre the level in the phone frame", LevelEditorIcons.CENTRE
	)
	button.name = &"Centre"
	button.pressed.connect(centre)
	host.add_child(button)
	host.add_child(LevelEditorWidgets.key_pill("One direction", "Shift"))


## Whether every cell [param placed] covers from [param cell] shows inside the phone frame.
func _is_in_phone(placed: LevelTile, cell: Vector2i, layer: int) -> bool:
	for covered: Vector2i in covered_cells(placed, cell, session.tileset):
		if not view.is_in_phone(covered, layer):
			return false
	return true
