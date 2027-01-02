class_name LevelEditorView
extends Node3D
## The level being edited, as the game shows it: baked as the game bakes it, under the same
## sun, in its biome, seen by the game's camera, with the grid on the layer being edited, what
## is on the others greyed out, the number of its layer on every tile, and the cursor. It bakes
## again after a change, once a frame however many there are. The view frames a level when it
## opens, and only zooms while it is edited. EDIT-01, EDIT-02, EDIT-04, EDIT-05, ARC-24.

const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
## The screen of the reference phone in points, and what its Dynamic Island and its home
## indicator leave of it.
const PHONE_SCREEN: Vector2 = Vector2(402.0, 874.0)
const PHONE_SAFE_AREA: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)

## How much of the height of the view the phone takes when the view shows the whole of it.
@export_range(0.1, 1.0, 0.01) var phone_share: float = 0.74

## The layer the grid lies on, 0 being the lowest.
var active_layer: int = 0:
	set(value):
		active_layer = value
		_grid.layer = value
		_numbers.layer = value
		_focus_layer()
		_show_cursor()
## Which hints it gives of what layer a tile is on.
var hints := LevelEditorLayerHints.new():
	set(value):
		hints.changed.disconnect(_show_hints)
		hints = value
		hints.changed.connect(_show_hints)
		_show_hints()

## Whether the outline of the phone is being looked at: the view then shows the whole of it.
var is_phone_shown: bool = false:
	set(value):
		is_phone_shown = value
		_zoom_to_fit()

var _hole: HoleData
var _build: HoleBuild
var _is_stale: bool = false
## What is under the pointer, once it has been over the level.
var _is_pointing: bool = false
var _pointed_cell: Vector2i
var _over: PlacedTile
var _next: HoleTile
## A ramp that shows as if the level had it, or null.
var _preview_ramp: HoleRamp

@onready var _biome: Biome = %Biome
@onready var _camera_rig: CameraRig = %CameraRig
@onready var _environment: LevelEnvironment = $LevelEnvironment
@onready var _grid: LevelEditorGrid = %Grid
@onready var _numbers: LevelEditorLayerNumbers = %Numbers
@onready var _cursor: LevelEditorCursor = %Cursor
@onready var _ramp_cursor: LevelEditorRampCursor = %RampCursor


func _init() -> void:
	hints.changed.connect(_show_hints)


func _ready() -> void:
	_grid.grid = TILES.grid
	_cursor.grid = TILES.grid
	_ramp_cursor.grid = TILES.grid


## Shows or hides the lines of the grid. The glass under the layer is one of the [member hints].
func show_grid_lines(are_shown: bool) -> void:
	_grid.are_lines_shown = are_shown


## Shows [param hole] in place of the one before, and frames it. One with no tiles is framed
## by the area of the grid.
func open(hole: HoleData) -> void:
	_hole = hole
	_bake()
	_camera_rig.frame(_level_bounds())
	_zoom_to_fit()


## Returns the camera, to zoom it and to hear of its zoom.
func get_camera_rig() -> CameraRig:
	return _camera_rig


## Returns where the screen of the reference phone is over the view, in the pixels of the
## viewport: what is inside is what the player sees of the level as it is now, before zooming.
func phone_rect() -> Rect2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var viewport_height: float = get_viewport().get_visible_rect().size.y
	var height: float = _phone_framing().size / camera.size * viewport_height
	var share: float = height / PHONE_SCREEN.y
	# The game puts the middle of the level in the middle of the screen's safe area.
	var middle: Vector2 = ScreenProjection.world_to_screen(camera, _level_bounds().get_center())
	return Rect2(middle - PHONE_SAFE_AREA.get_center() * share, PHONE_SCREEN * share)


## Shows the level again after it changed.
func refresh() -> void:
	if not _is_stale:
		_is_stale = true
		_bake.call_deferred()


## Shows [param biome] as the place around the level.
func show_biome(biome: BiomeConfig) -> void:
	_biome.apply(biome)


## Returns the cell of the layer being edited at [param at], in the pixels of the viewport.
func cell_at(at: Vector2) -> Vector2i:
	return _grid.cell_at_screen(get_viewport().get_camera_3d(), at)


## Returns the place on the layer being edited at [param at], in the pixels of the viewport:
## in tiles, a cell's middle being at its coordinates.
func place_at(at: Vector2) -> Vector2:
	return _grid.place_at_screen(get_viewport().get_camera_3d(), at)


## Returns the flexible ramp that shows at [param at], in the pixels of the viewport, as its
## place among those of the level, or -1. Of two it is the one added last, and one is found
## through what stands in front of it.
func ramp_at(at: Vector2) -> int:
	var camera: Camera3D = get_viewport().get_camera_3d()
	for index: int in range(_hole.ramps.size() - 1, -1, -1):
		var shape := HoleRampShape.new(_hole.ramps[index], TILES.grid)
		for section: int in HoleRampShape.SEGMENTS:
			var outline := PackedVector2Array()
			for corner: Vector3 in [
				shape.lefts[section],
				shape.rights[section],
				shape.rights[section + 1],
				shape.lefts[section + 1],
			]:
				outline.append(ScreenProjection.world_to_screen(camera, corner))
			if Geometry2D.is_point_in_polygon(at, outline):
				return index
	return -1


## Shows [param cell] of the layer being edited as the one under the pointer, until it is
## told again: [param over], the tile that stands there, or where that is null [param next],
## the one a press would place. With neither, only the place shows.
func point_at(cell: Vector2i, over: PlacedTile, next: HoleTile) -> void:
	_is_pointing = true
	_pointed_cell = cell
	_over = over
	_next = next
	_ramp_cursor.hide()
	_cursor.show()
	_preview(null)
	_show_cursor()


## Shows the cursor of [param tool], the ramp tool, in place of that of the tiles, and the ramp
## a click would add.
func show_ramp_tool(tool: LevelEditorRampTool) -> void:
	_is_pointing = false
	_cursor.hide()
	_ramp_cursor.show()
	_ramp_cursor.show_tool(tool)
	_numbers.leave_clear(_ramp_cursor.outline_in(get_viewport().get_camera_3d().global_basis))
	_preview(tool.get_ramp())


## Returns the level as it shows.
func get_build() -> HoleBuild:
	return _build


func _bake() -> void:
	_is_stale = false
	if _build != null:
		# It goes at the end of the frame, before it is drawn, and stays in the tree until then:
		# its water follows the size of the window.
		_build.queue_free()
	var shown: HoleData = _hole
	if _preview_ramp != null:
		shown = _hole.copy()
		shown.add_ramp(_preview_ramp)
	_build = TileHoleBuilder.new(TILES).bake(shown)
	add_child(_build)
	_environment.sun_shadow.show_hole(_build)
	_number_tiles()
	_focus_layer()
	_show_cursor()


func _preview(ramp: HoleRamp) -> void:
	var is_same: bool = ramp.equals(_preview_ramp) if ramp != null else _preview_ramp == null
	_preview_ramp = ramp
	if not is_same:
		refresh()


func _focus_layer() -> void:
	if _build != null:
		_build.focus_layer(active_layer if hints.is_active_layer_highlighted else -1)


## Numbers under the cursor are hidden: it is over them.
func _show_cursor() -> void:
	if not _is_pointing or _build == null:
		return
	if _over != null:
		_cursor.show_over(_over)
	else:
		var tile: CourseTile = TILES.find(_next.tile) if _next != null else CourseTile.new()
		var placed: HoleTile = _next if _next != null else HoleTile.new(tile.id)
		var new := PlacedTile.new(tile, placed, _pointed_cell, active_layer, TILES.grid)
		var below: Array[PlacedTile] = []
		for cell: Vector2i in new.cells:
			below.append(_highest_under(cell))
		_cursor.show_new(new, below, _next != null)
	var view: Basis = get_viewport().get_camera_3d().global_basis
	_numbers.leave_clear(_cursor.outline_in(view))


## The highest tile that shows over [param cell] under the layer being edited, or null.
func _highest_under(cell: Vector2i) -> PlacedTile:
	var highest: PlacedTile = null
	for tile: PlacedTile in _build.tiles:
		if tile.layer < active_layer and cell in tile.cells:
			if highest == null or tile.layer > highest.layer:
				highest = tile
	return highest


## Nothing is worked out for numbers that do not show.
func _number_tiles() -> void:
	_numbers.visible = hints.are_layers_numbered
	if _numbers.visible and _build != null:
		_numbers.show_build(_build, get_viewport().get_camera_3d(), TILES.grid)


func _show_hints() -> void:
	_grid.is_glass_shown = hints.are_layers_below_set_apart
	_cursor.is_height_shown = hints.is_placement_height_shown
	_number_tiles()
	_focus_layer()
	_show_cursor()


## Zooms so the whole phone shows while it is looked at, or the whole level.
func _zoom_to_fit() -> void:
	if _build == null:
		return
	if is_phone_shown:
		_camera_rig.zoom_to_height(_phone_framing().size / phone_share)
	else:
		_camera_rig.reset_zoom()


## How the game frames the level on the reference phone.
func _phone_framing() -> CameraFrameSettings:
	return CameraFrameSettings.to_fit_bounds(
		_level_bounds(),
		deg_to_rad(_camera_rig.config.elevation_degrees),
		DeviceScreen.new(PHONE_SCREEN, PHONE_SAFE_AREA),
		_camera_rig.config.frame_margin
	)


func _level_bounds() -> AABB:
	var bounds: AABB = _build.playing_bounds
	return bounds if bounds.has_surface() else _grid_bounds()


func _grid_bounds() -> AABB:
	var tile_size: float = TILES.grid.tile_size
	var area: Rect2 = Rect2(_grid.area)
	return AABB(
		Vector3(area.position.x, 0.0, area.position.y) * tile_size,
		Vector3(area.size.x, 0.0, area.size.y) * tile_size
	)
