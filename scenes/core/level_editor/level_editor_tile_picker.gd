class_name LevelEditorTilePicker
extends Control
## The pencil's tile picker, beside the tools: a line to search on, the kinds of tile as a
## row of pills that scrolls sideways, the favourites in a narrow column and the tiles in a
## grid of small pictures that scrolls, and under them how the pencil works: Draw, Erase and
## the turn of the tile. Under those hang the walls the picked tile is placed with and the
## Edges mode. It only shows and asks: the Pencil tool keeps what is picked.
##
## The picker is as high as its design, which has no walls and no Edges: those hang below
## it, so the rest stands where the design puts it.

signal search_changed(text: String)
## One of the kinds was picked: a CourseTile.Kind, or -1 for every tile.
signal kind_picked(kind: int)
signal tile_picked(id: StringName)
## The star of a tile was clicked.
signal favourite_toggled(id: StringName)
## Draw (false) or Erase (true) was picked.
signal erasing_picked(is_erasing: bool)
## The tile is asked to turn a quarter turn.
signal turn_requested
## One of the picked tile's sets of walls was picked, by its name.
signal variant_picked(variant: String)
signal edges_toggled(is_on: bool)

const WIDTH: float = 228.0
const GAP: int = 14
## The search line: its height above the underline, its icon and the room after it.
const SEARCH_HEIGHT: float = 28.0
const SEARCH_ICON: float = 14.0
const SEARCH_GAP: int = 7
## The pills of the kinds, and the room between them and their scrollbar.
const KIND_HEIGHT: float = 30.0
const KIND_ICON: float = 16.0
const KIND_GAP: int = 6
const KINDS_BOTTOM: int = 7
## The column of favourites: its width, the row of its star and the room between tiles.
const FAVOURITES_WIDTH: float = 36.0
const FAVOURITES_GAP: int = 4
const STAR_ROW: float = 22.0
const STAR_SIDE: float = 13.0
const STAR_STRENGTH: float = 0.7
## The list of tiles: its size, the room round its grid and between its tiles.
const LIST_SIZE: Vector2 = Vector2(178.0, 306.0)
const LIST_LEFT: int = 3
const LIST_TOP: int = 4
const LIST_RIGHT: int = 8
const LIST_BOTTOM: int = 4
const COLUMNS: int = 3
const COLUMN_GAP: int = 7
const ROW_GAP: int = 6
const NO_TILES: String = "No tiles match"
const NO_TILES_ROOM: float = 8.0
## The small pills under the tiles.
const MODE_HEIGHT: float = 26.0
const MODE_ICON: float = 12.0
const MODE_GAP: int = 6
const MODE_TYPE: float = 11.5
const MODE_LEFT: float = 7.0
const MODE_RIGHT: float = 9.0
## How many rows of pills the walls and Edges are given room for.
const WALL_ROWS: int = 2
## The scrollbars: always there, a faint track and a grabber in the ink.
const SCROLLBAR: float = 6.0
const SCROLLBAR_TRACK: Color = Color(0.5, 0.5, 0.5, 0.3)
## How far above a tile its name shows.
const TIP_GAP: float = 6.0

## The tiles the pictures are made of.
var tileset: CourseTileset:
	set(value):
		tileset = value
		thumbnails.tileset = value
## The maker of the tiles' pictures.
var thumbnails: LevelEditorTileThumbnails = LevelEditorTileThumbnails.new()

var _turns: int = 0
var _is_erasing: bool = false
var _is_shift_down: bool = false
var _are_scrollbars_watched: bool = false
var _column: BoxContainer
var _search: LineEdit
var _kinds_scroll: ScrollContainer
var _kinds: BoxContainer
var _favourites: BoxContainer
var _tiles_scroll: ScrollContainer
var _tiles: GridContainer
var _none: Label
var _draw: LevelEditorTilePill
var _erase: LevelEditorTilePill
var _walls: HFlowContainer
var _edges: LevelEditorTilePill
var _tip: PanelContainer
var _tip_words: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumbnails.name = &"Thumbnails"
	thumbnails.thumbnail_made.connect(_on_thumbnail_made)
	add_child(thumbnails)
	_column = LevelEditorWidgets.box(true, GAP)
	_column.name = &"Column"
	_column.custom_minimum_size.x = WIDTH
	_column.minimum_size_changed.connect(_place)
	add_child(_column)
	_add_search()
	_add_kinds()
	_add_lists()
	_add_modes()
	_add_walls()
	_add_tip()
	_style_scrollbars()
	_place()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_THEME_CHANGED:
			if _tiles_scroll != null:
				_style_scrollbars()
		NOTIFICATION_RESIZED:
			_place()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_is_shift_down = false
			_refresh_modes()


func _get_minimum_size() -> Vector2:
	return _column.get_combined_minimum_size() if _column != null else Vector2.ZERO


func _input(event: InputEvent) -> void:
	# While Shift is held the pencil erases: Erase shows as on.
	var key: InputEventKey = event as InputEventKey
	if key != null and key.keycode == KEY_SHIFT and not key.echo:
		_is_shift_down = key.pressed
		_refresh_modes()


## Writes [param text] on the search line, when it holds something else.
func show_search(text: String) -> void:
	if _search.text != text:
		_search.text = text


## Shows one pill for each of [param names], the kinds of tile by their number, with the
## icon [param icons] names for it, and the one of [param picked] on.
func show_kinds(
	names: Dictionary[int, String], icons: Dictionary[int, StringName], picked: int
) -> void:
	if _kinds.get_child_count() != names.size():
		_empty(_kinds)
		for kind: int in names:
			var icon: StringName = icons.get(kind, &"")
			var pill: LevelEditorTilePill = _pill(names[kind], icon, "")
			pill.name = names[kind]
			pill.toggle_mode = true
			pill.height = KIND_HEIGHT
			pill.icon_size = KIND_ICON
			pill.set_meta(&"kind", kind)
			pill.pressed.connect(_on_kind_pressed.bind(pill))
			_kinds.add_child(pill)
	for pill: LevelEditorTilePill in _kinds.get_children():
		var kind: int = pill.get_meta(&"kind")
		if kind == picked and not pill.button_pressed:
			# A kind picked from elsewhere may be out of sight in the row.
			_kinds_scroll.ensure_control_visible.call_deferred(pill)
		pill.set_pressed_no_signal(kind == picked)


## Shows [param tiles] in the list and [param favourites] in their column, as they look
## turned [param turns] quarter turns, with the one called [param picked] marked.
func show_tiles(
	tiles: Array[CourseTile], favourites: Array[CourseTile], picked: StringName, turns: int
) -> void:
	_turns = turns
	_fill(_tiles, tiles, true)
	_fill(_favourites, favourites, false)
	_tiles.visible = not tiles.is_empty()
	_none.visible = tiles.is_empty()
	var starred: Array[StringName] = []
	for tile: CourseTile in favourites:
		starred.append(tile.id)
	for cell: LevelEditorTileButton in _cells():
		var id := StringName(cell.name)
		cell.is_picked = id == picked
		cell.is_favourite = starred.has(id)
		var picture: Texture2D = thumbnails.texture_of(id, turns)
		# A tile keeps the picture it has until the new one is made.
		if picture != null:
			cell.thumbnail = picture


## Shows how the pencil works: whether it erases, and whether it is in its Edges mode.
func show_modes(is_erasing: bool, is_edge_mode: bool) -> void:
	_is_erasing = is_erasing
	_edges.set_pressed_no_signal(is_edge_mode)
	_refresh_modes()


## Shows the sets of walls of the picked tile by [param names], after Edges, with the one
## called [param picked] on.
func show_variants(names: PackedStringArray, picked: String) -> void:
	var shown := PackedStringArray()
	for pill: LevelEditorTilePill in _variant_pills():
		shown.append(pill.text)
	if shown != names:
		for pill: LevelEditorTilePill in _variant_pills():
			_walls.remove_child(pill)
			pill.queue_free()
		for variant: String in names:
			var pill: LevelEditorTilePill = _mode_pill(
				variant, &"", "Place the tile with these walls"
			)
			pill.name = "Variant %s" % variant
			pill.toggle_mode = true
			pill.pressed.connect(_on_variant_pressed.bind(pill))
			_walls.add_child(pill)
	for pill: LevelEditorTilePill in _variant_pills():
		pill.set_pressed_no_signal(pill.text == picked)


## Makes every picture again: the colours they were drawn in changed. A tile keeps its old
## picture until the new one is made.
func redraw_thumbnails() -> void:
	thumbnails.forget()
	for cell: LevelEditorTileButton in _cells():
		thumbnails.texture_of(StringName(cell.name), _turns)


## The tiles shown in the list, in their order.
func get_tile_buttons() -> Array[LevelEditorTileButton]:
	return _cells_of(_tiles)


## The tiles shown among the favourites, in their order.
func get_favourite_buttons() -> Array[LevelEditorTileButton]:
	return _cells_of(_favourites)


func _add_search() -> void:
	var line := MarginContainer.new()
	line.name = &"SearchLine"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The underline lies under the line, not inside it.
	line.add_theme_constant_override(&"margin_bottom", ceili(LevelEditorLook.OUTLINE))
	line.draw.connect(_draw_search_line.bind(line))
	var row: BoxContainer = LevelEditorWidgets.box(false, SEARCH_GAP)
	row.custom_minimum_size.y = SEARCH_HEIGHT
	row.add_child(LevelEditorWidgets.picture(LevelEditorIcons.SEARCH, SEARCH_ICON))
	_search = LevelEditorWidgets.field("Search tiles", false)
	_search.name = &"Search"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: StringName in [&"normal", &"focus", &"read_only"]:
		_search.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_search.text_changed.connect(search_changed.emit)
	row.add_child(_search)
	line.add_child(row)
	_column.add_child(line)


func _add_kinds() -> void:
	_kinds_scroll = ScrollContainer.new()
	_kinds_scroll.name = &"KindsScroll"
	_kinds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_kinds_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kinds_scroll.custom_minimum_size.x = WIDTH
	var room := MarginContainer.new()
	room.add_theme_constant_override(&"margin_bottom", KINDS_BOTTOM)
	_kinds = LevelEditorWidgets.box(false, KIND_GAP)
	_kinds.name = &"Kinds"
	room.add_child(_kinds)
	_kinds_scroll.add_child(room)
	_column.add_child(_kinds_scroll)


func _add_lists() -> void:
	var row: BoxContainer = LevelEditorWidgets.box(false, GAP)
	var column: BoxContainer = LevelEditorWidgets.box(true, FAVOURITES_GAP)
	column.custom_minimum_size.x = FAVOURITES_WIDTH
	var head := CenterContainer.new()
	head.custom_minimum_size = Vector2(FAVOURITES_WIDTH, STAR_ROW)
	head.modulate.a = STAR_STRENGTH
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(LevelEditorWidgets.picture(LevelEditorIcons.STAR, STAR_SIDE))
	column.add_child(head)
	_favourites = LevelEditorWidgets.box(true, FAVOURITES_GAP)
	_favourites.name = &"Favourites"
	column.add_child(_favourites)
	row.add_child(column)
	_tiles_scroll = ScrollContainer.new()
	_tiles_scroll.name = &"TilesScroll"
	_tiles_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tiles_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_tiles_scroll.custom_minimum_size = LIST_SIZE
	_tiles_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_tiles_scroll.get_v_scroll_bar().value_changed.connect(_on_list_scrolled)
	var room := MarginContainer.new()
	room.add_theme_constant_override(&"margin_left", LIST_LEFT)
	room.add_theme_constant_override(&"margin_top", LIST_TOP)
	room.add_theme_constant_override(&"margin_right", LIST_RIGHT)
	room.add_theme_constant_override(&"margin_bottom", LIST_BOTTOM)
	var inside: BoxContainer = LevelEditorWidgets.box(true, 0)
	_tiles = GridContainer.new()
	_tiles.name = &"Tiles"
	_tiles.columns = COLUMNS
	_tiles.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	_tiles.add_theme_constant_override(&"v_separation", ROW_GAP)
	inside.add_child(_tiles)
	_none = LevelEditorWidgets.label(NO_TILES)
	_none.name = &"None"
	_none.add_theme_font_override(&"font", LevelEditorLook.font(LevelEditorLook.MEDIUM))
	_none.modulate.a = LevelEditorLook.HINT
	_none.visible = false
	var line: float = _none.get_theme_default_font().get_height(LevelEditorLook.CONTROL_SIZE)
	_none.custom_minimum_size.y = ceilf(line + NO_TILES_ROOM * 2.0)
	inside.add_child(_none)
	room.add_child(inside)
	_tiles_scroll.add_child(room)
	row.add_child(_tiles_scroll)
	_column.add_child(row)


func _add_modes() -> void:
	var row: BoxContainer = LevelEditorWidgets.box(false, MODE_GAP)
	row.name = &"Modes"
	_draw = _mode_pill("Draw", LevelEditorIcons.PEN, "Draw tiles")
	_draw.name = &"Draw"
	_draw.toggle_mode = true
	_draw.pressed.connect(_on_mode_pressed.bind(false))
	row.add_child(_draw)
	_erase = _mode_pill("Erase", LevelEditorIcons.ERASE, "Erase tiles (or hold Shift)")
	_erase.name = &"Erase"
	_erase.key_hint = "Shift"
	_erase.on_color = LevelEditorLook.REMOVE
	_erase.toggle_mode = true
	_erase.pressed.connect(_on_mode_pressed.bind(true))
	row.add_child(_erase)
	var turn: LevelEditorTilePill = _mode_pill("", LevelEditorIcons.ROTATE, "Rotate the tile (R)")
	turn.name = &"Turn"
	turn.key_hint = "R"
	turn.pressed.connect(turn_requested.emit)
	row.add_child(turn)
	_column.add_child(row)
	_refresh_modes()


## The walls of the picked tile and the Edges mode: the design has neither, so they hang
## under the picker in its own pills.
func _add_walls() -> void:
	_walls = HFlowContainer.new()
	_walls.name = &"Walls"
	_walls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walls.add_theme_constant_override(&"h_separation", MODE_GAP)
	_walls.add_theme_constant_override(&"v_separation", MODE_GAP)
	_edges = _mode_pill(
		"Edges", LevelEditorIcons.WALLS, "Click an edge of a tile to switch its wall"
	)
	_edges.name = &"Edges"
	_edges.toggle_mode = true
	_edges.toggled.connect(edges_toggled.emit)
	_walls.add_child(_edges)
	add_child(_walls)


## The name of the tile under the pointer: a small tag in the ink, as the editor's hints.
func _add_tip() -> void:
	_tip = PanelContainer.new()
	_tip.name = &"Tip"
	_tip.theme_type_variation = &"TooltipPanel"
	_tip.top_level = true
	_tip.z_index = 1
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	_tip_words = Label.new()
	_tip_words.theme_type_variation = &"TooltipLabel"
	_tip.add_child(_tip_words)
	add_child(_tip)


func _pill(text: String, icon: StringName, hint: String) -> LevelEditorTilePill:
	var pill := LevelEditorTilePill.new()
	pill.text = text
	pill.icon = LevelEditorIcons.texture(icon)
	pill.tooltip_text = hint
	return pill


func _mode_pill(text: String, icon: StringName, hint: String) -> LevelEditorTilePill:
	var pill: LevelEditorTilePill = _pill(text, icon, hint)
	pill.height = MODE_HEIGHT
	pill.icon_size = MODE_ICON
	pill.type_size = MODE_TYPE
	pill.padding_left = MODE_LEFT if pill.icon != null else MODE_RIGHT
	pill.padding_right = MODE_RIGHT
	return pill


## Shows [param tiles] in [param list], as tiles of the list or as favourites. Nothing is
## made again when the list already shows them.
func _fill(list: Container, tiles: Array[CourseTile], is_list: bool) -> void:
	var shown: Array[StringName] = []
	for cell: LevelEditorTileButton in _cells_of(list):
		shown.append(StringName(cell.name))
	var wanted: Array[StringName] = []
	for tile: CourseTile in tiles:
		wanted.append(tile.id)
	if shown == wanted:
		return
	_tip.visible = false
	_empty(list)
	for tile: CourseTile in tiles:
		var cell: LevelEditorTileButton
		if is_list:
			cell = LevelEditorTileButton.new()
		else:
			cell = LevelEditorTileButton.new(
				LevelEditorTileButton.SMALL_SIDE, LevelEditorTileButton.SMALL_PICTURE_SIDE, false
			)
		cell.name = String(tile.id)
		cell.tile_name = tile.display_name
		cell.picked.connect(tile_picked.emit.bind(tile.id))
		cell.favourite_toggled.connect(favourite_toggled.emit.bind(tile.id))
		cell.hover_changed.connect(_on_tile_hover_changed.bind(cell))
		list.add_child(cell)


func _empty(list: Node) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()


func _cells() -> Array[LevelEditorTileButton]:
	return _cells_of(_tiles) + _cells_of(_favourites)


func _cells_of(list: Node) -> Array[LevelEditorTileButton]:
	var cells: Array[LevelEditorTileButton] = []
	for child: Node in list.get_children():
		cells.append(child as LevelEditorTileButton)
	return cells


func _variant_pills() -> Array[LevelEditorTilePill]:
	var pills: Array[LevelEditorTilePill] = []
	for child: Node in _walls.get_children():
		if child != _edges:
			pills.append(child as LevelEditorTilePill)
	return pills


func _refresh_modes() -> void:
	if _erase == null:
		return
	var is_erasing: bool = _is_erasing or _is_shift_down
	_draw.set_pressed_no_signal(not is_erasing)
	_erase.set_pressed_no_signal(is_erasing)


## Puts the column where the picker is, and the walls under it.
func _place() -> void:
	if _walls == null:
		return
	update_minimum_size()
	_column.position = Vector2.ZERO
	_column.size = _column.get_combined_minimum_size()
	_walls.position = Vector2(0.0, _column.size.y + GAP)
	_walls.custom_minimum_size = Vector2(
		WIDTH, MODE_HEIGHT * WALL_ROWS + MODE_GAP * (WALL_ROWS - 1)
	)
	_walls.size = _walls.custom_minimum_size


## The scrollbars are always there: a faint track, and a grabber in the ink only when
## there is something to scroll.
func _style_scrollbars() -> void:
	for bar: ScrollBar in [_kinds_scroll.get_h_scroll_bar(), _tiles_scroll.get_v_scroll_bar()]:
		if not _are_scrollbars_watched:
			bar.changed.connect(_style_scrollbar.bind(bar))
		_style_scrollbar(bar)
	_are_scrollbars_watched = true


func _style_scrollbar(bar: ScrollBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = SCROLLBAR_TRACK
	track.set_corner_radius_all(roundi(SCROLLBAR * 0.5))
	track.set_content_margin_all(SCROLLBAR * 0.5)
	for state: StringName in [&"scroll", &"scroll_focus"]:
		bar.add_theme_stylebox_override(state, track)
	var grabber: StyleBox = StyleBoxEmpty.new()
	if bar.max_value - bar.min_value > bar.page:
		var solid := StyleBoxFlat.new()
		solid.bg_color = LevelEditorLook.ink_of(self)
		solid.set_corner_radius_all(roundi(SCROLLBAR * 0.5))
		grabber = solid
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(state, grabber)


func _draw_search_line(line: Control) -> void:
	var y: float = SEARCH_HEIGHT + LevelEditorLook.OUTLINE * 0.5
	line.draw_line(
		Vector2(0.0, y),
		Vector2(line.size.x, y),
		LevelEditorLook.ink_of(line),
		LevelEditorLook.OUTLINE
	)


func _on_kind_pressed(pill: LevelEditorTilePill) -> void:
	for other: LevelEditorTilePill in _kinds.get_children():
		other.set_pressed_no_signal(other == pill)
	_kinds_scroll.ensure_control_visible(pill)
	var kind: int = pill.get_meta(&"kind")
	kind_picked.emit(kind)


func _on_mode_pressed(is_erasing: bool) -> void:
	_is_erasing = is_erasing
	_refresh_modes()
	erasing_picked.emit(is_erasing)


func _on_variant_pressed(pill: LevelEditorTilePill) -> void:
	for other: LevelEditorTilePill in _variant_pills():
		other.set_pressed_no_signal(other == pill)
	variant_picked.emit(pill.text)


func _on_tile_hover_changed(is_over: bool, cell: LevelEditorTileButton) -> void:
	_tip.visible = is_over
	if not is_over:
		return
	_tip_words.text = cell.tile_name
	_tip.reset_size()
	var above: Vector2 = cell.global_position + Vector2(cell.size.x * 0.5, -TIP_GAP)
	_tip.global_position = (above - Vector2(_tip.size.x * 0.5, _tip.size.y)).round()


func _on_list_scrolled(_value: float) -> void:
	_tip.visible = false


func _on_thumbnail_made(tile_id: StringName, turns: int) -> void:
	if turns != _turns:
		return
	var picture: Texture2D = thumbnails.texture_of(tile_id, turns)
	for cell: LevelEditorTileButton in _cells():
		if StringName(cell.name) == tile_id:
			cell.thumbnail = picture
