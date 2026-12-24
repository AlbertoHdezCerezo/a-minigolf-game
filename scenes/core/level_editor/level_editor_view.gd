class_name LevelEditorView
extends Node3D
## The editor's one view of the level: the level baked as the game would play it, in its
## biome, seen from the game's raised angle. The view zooms between two limits and turns
## round the middle of the level; it never pans, because a level has to fit a phone. A grid
## shows the cells of the layer being edited, and the phone frame shows what a phone holds.

## The view zoomed or turned: what is drawn over it has to follow.
signal view_changed

## The closest and the furthest the view zooms: 1 shows the phone frame at its design size.
const ZOOM_MIN: float = 0.5
const ZOOM_MAX: float = 3.0
## How much one step of the wheel or of the buttons zooms.
const ZOOM_STEP: float = 1.15
## The height of the view above the horizon, as in the game.
const ELEVATION_DEGREES: float = 45.0
## Where the view starts, turned round the level.
const START_YAW_DEGREES: float = 45.0
## How much of the view's height the phone frame takes at zoom 1, and its width for its
## height: 306 x 664 on the design's 1280 x 800 screen.
const PHONE_HEIGHT_SHARE: float = 664.0 / 800.0
const PHONE_ASPECT: float = 306.0 / 664.0
## How wide the phone frame is in the world, across the view: a level has to fit in it.
const PHONE_WIDTH: float = 2.4

## How strong the lines of the grid are: the more the ink stands out from the sky, the
## fainter the lines, so the grid is as quiet over every biome.
const GRID_OPACITY_FAINT: float = 0.22
const GRID_OPACITY: float = 0.3
const GRID_OPACITY_STRONG: float = 0.4
## How much the ink stands out from the sky, as a contrast ratio, before the lines are made
## fainter.
const GRID_CONTRAST_HIGH: float = 7.0
const GRID_CONTRAST_FAIR: float = 4.5

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const GRID_SHADER: Shader = preload("res://scenes/core/level_editor/level_editor_grid.gdshader")

const _VIEW_DEPTH: float = 16.0
const _GRID_SIZE: float = 12.0
## How far above the floors of its layer the grid is drawn, so both show.
const _GRID_LIFT: float = 0.002

## How close the view is: 1 shows the phone frame at its design size. Kept within the limits.
var zoom: float = 1.0:
	set(value):
		zoom = clampf(value, ZOOM_MIN, ZOOM_MAX)
		_refresh_camera()
## How far the view is turned round the level.
var yaw_degrees: float = START_YAW_DEGREES:
	set(value):
		yaw_degrees = wrapf(value, -180.0, 180.0)
		_refresh_camera()
## Whether the sky is the editor's, a glow round the middle of the screen, or the game's,
## in bands by height. Setting it paints the sky again: a game played in the editor paints
## its own.
var is_sky_round: bool = true:
	set(value):
		is_sky_round = value
		if _biome != null:
			_biome.sky_roundness = 1.0 if value else 0.0

## Whether the grid shows.
var is_grid_visible: bool = true:
	set(value):
		is_grid_visible = value
		if _grid != null:
			_grid.visible = value
## Where the level's biome is read from.
var biomes: BiomeLibrary = BiomeLibrary.new()
## A ramp shown with the level though it is not in it yet: the one a click would add. Null
## shows none.
var preview_ramp: LevelRamp:
	set(value):
		var is_same: bool = value == preview_ramp
		if value != null and preview_ramp != null:
			is_same = value.equals(preview_ramp)
		preview_ramp = value
		if not is_same:
			_is_stale = true

var _session: LevelEditorSession
var _course: Course
var _is_stale: bool = false
var _shown_biome: StringName
## The biome shown in place of the level's file while it is being changed, or null.
var _draft: BiomeConfig
var _pivot: Node3D
var _camera: Camera3D
var _grid: MeshInstance3D
var _grid_material: ShaderMaterial
var _biome: Biome
var _biome_watcher: BiomeFileWatcher


func _ready() -> void:
	# As the game's camera: a view that is turned is drawn where it is, not a tick late.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_biome = BIOME_SCENE.instantiate()
	add_child(_biome)
	_biome.sky_roundness = 1.0 if is_sky_round else 0.0
	_biome_watcher = BiomeFileWatcher.new()
	add_child(_biome_watcher)
	_biome_watcher.biome_changed.connect(_on_biome_watcher_biome_changed)
	_pivot = Node3D.new()
	add_child(_pivot)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = _VIEW_DEPTH
	_camera.position.z = _VIEW_DEPTH * 0.5
	_pivot.add_child(_camera)
	_grid = MeshInstance3D.new()
	_grid.name = &"Grid"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _GRID_SIZE
	_grid.mesh = plane
	_grid_material = ShaderMaterial.new()
	_grid_material.shader = GRID_SHADER
	_grid.material_override = _grid_material
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grid.visible = is_grid_visible
	add_child(_grid)
	_refresh_camera()


func _exit_tree() -> void:
	# The sky's look is shared by every scene: the game gets its own back.
	if _biome != null:
		_biome.sky_roundness = 0.0


func _process(_delta: float) -> void:
	if _is_stale:
		_is_stale = false
		_rebuild()


## Shows what [param session] is working on, and follows it as it changes.
func show_session(session: LevelEditorSession) -> void:
	_session = session
	_session.level_changed.connect(_on_session_changed)
	_session.hidden_layers_changed.connect(_on_session_changed)
	_session.active_layer_changed.connect(_refresh_grid)
	_session.tileset.grid.changed.connect(_on_session_changed)
	_grid_material.set_shader_parameter(&"tile_size", _session.tileset.grid.tile_size)
	_rebuild()
	_refresh_grid()


## Zooms in by [param steps] of the wheel, or out when they are negative.
func zoom_by(steps: float) -> void:
	zoom *= pow(ZOOM_STEP, steps)


## The cell of the active layer under [param screen_point], a point of the viewport.
func cell_at(screen_point: Vector2) -> Vector2i:
	return Vector2i(grid_point_at(screen_point).round())


## The point of the grid under [param screen_point] on the active layer, in cells: whole
## numbers are the middles of cells.
func grid_point_at(screen_point: Vector2) -> Vector2:
	# The view is flat: every point of the screen looks the same way, from its own place.
	var eye: Transform3D = _camera.global_transform
	var offset: Vector2 = (screen_point - _screen_size() * 0.5) * _metres_per_pixel()
	var from: Vector3 = eye.origin + eye.basis.x * offset.x - eye.basis.y * offset.y
	var looking: Vector3 = -eye.basis.z
	if is_zero_approx(looking.y):
		return Vector2.ZERO
	# The line of sight, not a ray: the layer may lie behind where the line starts.
	var along: float = (layer_height(_session.active_layer) - from.y) / looking.y
	var point: Vector3 = from + looking * along
	return Vector2(point.x, point.z) / _session.tileset.grid.tile_size


## The two ends of the edge of [param cell] on [param side], as points of the viewport.
func edge_outline(cell: Vector2i, layer: int, side: int) -> PackedVector2Array:
	var corners: PackedVector2Array = cell_outline(cell, layer)
	var first: int = GridSide.SIDES.find(side)
	return PackedVector2Array([corners[first], corners[(first + 1) % corners.size()]])


## The four corners of [param cell] on [param layer], as points of the viewport, clockwise
## from the north-west one.
func cell_outline(cell: Vector2i, layer: int) -> PackedVector2Array:
	var half: float = _session.tileset.grid.tile_size * 0.5
	var middle: Vector3 = cell_position(cell, layer)
	var outline := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		outline.append(screen_position(middle + Vector3(corner.x, 0.0, corner.y) * half))
	return outline


## The middle of [param cell] on [param layer], in the world.
func cell_position(cell: Vector2i, layer: int) -> Vector3:
	var tile_size: float = _session.tileset.grid.tile_size
	return Vector3(cell.x * tile_size, layer_height(layer), cell.y * tile_size)


## The height of the floors of [param layer] in the world.
func layer_height(layer: int) -> float:
	return layer * _session.tileset.grid.height_step


## Where a point of the world shows on the viewport.
func screen_position(world_point: Vector3) -> Vector2:
	var seen: Vector3 = _camera.global_transform.affine_inverse() * world_point
	return _screen_size() * 0.5 + Vector2(seen.x, -seen.y) / _metres_per_pixel()


## The phone frame on a viewport of [param viewport_size]: centred, and as large as the
## zoom makes it, or as [param at_zoom] would when it is given.
func phone_rect(viewport_size: Vector2, at_zoom: float = zoom) -> Rect2:
	var height: float = viewport_size.y * PHONE_HEIGHT_SHARE * at_zoom
	var size := Vector2(height * PHONE_ASPECT, height)
	return Rect2((viewport_size - size) * 0.5, size)


## Draws the grid in [param ink] over [param sky], the colour behind it: fainter the more
## the ink stands out.
func show_grid_over(sky: Color, ink: Color) -> void:
	_grid_material.set_shader_parameter(&"line_color", Color(ink, grid_opacity(sky, ink)))


## How strong the grid's lines are in [param ink] over [param sky].
static func grid_opacity(sky: Color, ink: Color) -> float:
	var contrast: float = LevelEditorLook.contrast(sky, ink)
	if contrast > GRID_CONTRAST_HIGH:
		return GRID_OPACITY_FAINT
	if contrast > GRID_CONTRAST_FAIR:
		return GRID_OPACITY
	return GRID_OPACITY_STRONG


## Whether the middle of [param cell] on [param layer] shows inside the phone frame, the
## way the view is turned now.
func is_in_phone(cell: Vector2i, layer: int) -> bool:
	var on_screen: Vector2 = screen_position(cell_position(cell, layer))
	return phone_rect(_screen_size()).has_point(on_screen)


## Shows [param biome] as it is changed, in place of the file of the level's biome. With
## null the level's biome is read from its file again.
func show_biome_draft(biome: BiomeConfig) -> void:
	_draft = biome
	_biome_watcher.stop()
	_shown_biome = &""
	if biome != null:
		_biome.apply(biome)
		view_changed.emit()
	else:
		_is_stale = true


## The biome the level is shown in, or null before it is read.
func get_biome() -> BiomeConfig:
	return _biome.config


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


## How much of the world one pixel of the view shows.
func _metres_per_pixel() -> float:
	return _camera.size / _screen_size().y


func _refresh_camera() -> void:
	if _camera == null:
		return
	_pivot.rotation_degrees = Vector3(-ELEVATION_DEGREES, yaw_degrees, 0.0)
	# At zoom 1 the phone frame is PHONE_WIDTH across.
	_camera.size = PHONE_WIDTH / (PHONE_HEIGHT_SHARE * PHONE_ASPECT) / zoom
	view_changed.emit()


func _refresh_grid() -> void:
	_grid.position.y = layer_height(_session.active_layer) + _GRID_LIFT


func _rebuild() -> void:
	if _course != null:
		remove_child(_course)
		_course.queue_free()
	var shown: LevelData = _session.visible_level()
	if preview_ramp != null:
		shown.ramps.append(preview_ramp)
	_course = LevelCourseBuilder.new(_session.tileset).build(shown)
	add_child(_course)
	var biome: StringName = _session.level.biome
	if _draft == null and (biome != _shown_biome or _biome_watcher.path.is_empty()):
		_shown_biome = biome
		var path: String = biomes.path_of(biome)
		_biome_watcher.watch(path if not path.is_empty() else biomes.path_of(BiomeLibrary.DEFAULT))


func _on_session_changed() -> void:
	_is_stale = true


func _on_biome_watcher_biome_changed(biome: BiomeConfig) -> void:
	_biome.apply(biome)
	view_changed.emit()
