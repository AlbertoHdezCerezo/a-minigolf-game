class_name LevelEditorMoveTool
extends LevelEditorTool
## The Move tool: a drag slides the whole level, every layer and the ground under it, by
## whole cells. With Shift it slides along one axis only. While the tool is picked the
## tiles that fall outside the phone frame are marked and counted, and its option puts the
## level back in the middle of the frame.

const MARK_COLOR: Color = LevelEditorLook.REMOVE

var _from: Vector2i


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
	if not is_one_axis:
		return by
	return Vector2i(by.x, 0) if absi(by.x) >= absi(by.y) else Vector2i(0, by.y)


## How far [param level] has to slide for the middle of its tiles to be on the cell (0, 0),
## the middle of the phone frame. An empty level stays.
static func centre_offset(level: LevelData, tileset: CourseTileset) -> Vector2i:
	var cells: Array[Vector2i] = []
	for layer: LevelLayer in level.layers:
		for cell: Vector2i in layer.tiles:
			var tile: CourseTile = tileset.find(layer.tiles[cell].tile)
			if tile == null:
				cells.append(cell)
				continue
			for step: Vector2i in tile.cells_at(layer.tiles[cell].turns):
				cells.append(cell + step)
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
	pointer_shape = Input.CURSOR_MOVE


func get_label() -> String:
	return "Move"


func get_hint() -> String:
	return "Move: drag the whole level"


func press(point: Vector2, _is_alternate: bool) -> void:
	_from = cell_of(point)
	_edit = session.begin("Move level")


func drag(point: Vector2, is_alternate: bool) -> void:
	var by: Vector2i = slide(_from, cell_of(point), is_alternate)
	if _edit == null or _is_same_step(by, false):
		return
	_edit.batch(
		func() -> void:
			_edit.reset()
			move(_edit, session.level, by)
	)


## Puts the level in the middle of the phone frame, as one step of undo.
func centre() -> void:
	var edit: LevelEdit = session.begin("Centre level")
	move(edit, session.level, centre_offset(session.level, session.tileset))
	session.commit(edit)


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


func get_mark_color() -> Color:
	return MARK_COLOR


## Whether every cell [param placed] covers from [param cell] shows inside the phone frame.
func _is_in_phone(placed: LevelTile, cell: Vector2i, layer: int) -> bool:
	var tile: CourseTile = session.tileset.find(placed.tile)
	var covered: Array[Vector2i] = [Vector2i.ZERO]
	if tile != null:
		covered = tile.cells_at(placed.turns)
	for step: Vector2i in covered:
		if not view.is_in_phone(cell + step, layer):
			return false
	return true


func get_mark_note(count: int) -> String:
	return "%d %s outside the phone" % [count, "tile is" if count == 1 else "tiles are"]


func get_mark_note_place() -> LevelEditorOverlay.NotePlace:
	return LevelEditorOverlay.NotePlace.BAR


func add_options(host: Control) -> void:
	var button: LevelEditorButton = LevelEditorWidgets.pill(
		"Centre in phone", "Centre the level in the phone frame", LevelEditorIcons.CENTRE
	)
	button.name = &"Centre"
	button.pressed.connect(centre)
	host.add_child(button)
	host.add_child(LevelEditorWidgets.key_pill("One direction", "Shift"))
