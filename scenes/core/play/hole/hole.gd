class_name Hole
extends Node3D
## One hole in play: places its model, its biome, its sun and wind, the ball and its cutout,
## the camera, the shot and its HUD, and wires them. A wide sensor below the model says when
## the ball has fallen out. The model is baked from tiles when the hole is opened; another hole
## can take its place. No rules of its own: what the hole's status is and what happens next
## belong to LevelGameLoop. A ball in the cup or in the water gets no occlusion cutout. LVL-01,
## FLOW-01, FLOW-03, FLOW-04, SCN-05, SCN-07, SCN-08, ARC-10, FLOW-07, FLOW-08, FLOW-09.

## The ball dropped below the model's out-of-bounds height, or fell into its water (FLOW-04).
signal ball_fell_out
## The hole changed: another model is in place, with another tee and cup.
signal build_changed

## The tiles a hole file is built from.
const _TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

## The hole's sun and wind, the same under any biome.
@export var environment: LevelEnvironmentConfig

## The place around the hole: the biome of the hole in play, or the one last applied.
var biome: BiomeConfig
## The tiles of the hole in play: the one last opened, or null before the first one.
var data: HoleData:
	get:
		return _data
## The model of the hole in play, baked from [member data], or null before the first one.
var build: HoleBuild:
	get:
		return _build
## The ball in play.
var ball: Ball:
	get:
		return _ball

## The camera that shows the hole.
var camera_rig: CameraRig:
	get:
		return _camera_rig

## Whether the hole stands still, the ball too: held in the middle of a roll, it goes on from there
## as it was (FLOW-09).
var is_held: bool = false:
	set(value):
		if value == is_held:
			return
		is_held = value
		_ball.is_held = value
		_shot_controller.is_held = value
## How far up [method lift_picture] shows the hole, in design pixels.
var picture_lift: float = 0.0

var _data: HoleData
var _build: HoleBuild

@onready var _biome: Biome = %Biome
@onready var _environment: LevelEnvironment = %LevelEnvironment
@onready var _biome_watcher: BiomeFileWatcher = %BiomeFileWatcher
@onready var _ball: Ball = %Ball
@onready var _cutout: HoleCutout = %HoleCutout
@onready var _camera_rig: CameraRig = %CameraRig
@onready var _shot_controller: ShotController = %ShotController
@onready var _out_of_bounds: Area3D = %OutOfBounds
@onready var _out_of_bounds_shape: CollisionShape3D = %OutOfBoundsShape


func _ready() -> void:
	_biome_watcher.biome_changed.connect(apply_biome)
	_biome_watcher.biome_refused.connect(_on_biome_watcher_biome_refused)
	_out_of_bounds.body_entered.connect(_on_out_of_bounds_body_entered)
	_camera_rig.subject = _ball
	_cutout.ball = _ball
	_environment.sun_shadow.follow_ball(_ball.shown)
	apply_environment(environment)


## Plays the hole file at `path` (see HoleStore). A file that is not a hole is refused
## with an error, and the hole in play stays.
func open_file(path: String) -> void:
	var parsed: Parsed = HoleData.store.load_from(path)
	if parsed.value == null:
		push_error("Hole: %s is not a hole. %s" % [path, parsed.error])
		return
	var hole: HoleData = parsed.value
	open_hole(hole)


## Plays `hole`: its tiles are baked into a model that takes the place of the hole in play,
## in the biome the hole names, with the ball on its tee.
func open_hole(hole: HoleData) -> void:
	_data = hole
	show_biome(hole.biome)
	_open(TileHoleBuilder.new(_TILES).bake(hole))
	_cutout.show_hole(_build, hole, _TILES.grid)


## Puts the ball back on the tee, at rest, drops any shot being aimed and eases the view back
## to the whole hole (FLOW-01, FLOW-03, SCN-08).
func reset() -> void:
	_shot_controller.cancel()
	_camera_rig.reset_zoom()
	_cutout.start_again()
	if _build != null and _build.tee != null:
		_ball.place_at(_build.tee.ball_position(_ball.config.radius))


## Lets the player shoot, or not: off, no pull-back aims or shoots, and the shot being aimed
## or on its way is dropped. On by default.
func set_shooting_enabled(is_enabled: bool) -> void:
	_shot_controller.enabled = is_enabled


## Shows `config` as the place around the hole.
func apply_biome(config: BiomeConfig) -> void:
	biome = config
	_biome.apply(config)


## Shows `config` as the hole's sun and wind.
func apply_environment(config: LevelEnvironmentConfig) -> void:
	environment = config
	_environment.apply(config)


## Shows the hole as it lies behind the menu, without moving it: its picture slid down by
## [param pixels], up if negative, and the fog [param share] of the way to [param fog_heights],
## a top and a bottom. It looks [param sunk] metres lower in that fog, and [param size] as large
## as in its place. A shot being aimed stays under the finger (FLOW-08, FRONT-01).
func show_behind_menu(
	pixels: float, fog_heights: Vector2, share: float, sunk: float, size: float = 1.0
) -> void:
	_camera_rig.slide_picture(pixels, sunk, size)
	_biome.shift_fog(fog_heights, share, sunk)
	_shot_controller.measure_again()


## Shows the hole [param pixels] higher on the screen, wherever else it is shown. A shot being aimed
## stays under the finger (FLOW-09).
func lift_picture(pixels: float) -> void:
	picture_lift = pixels
	_camera_rig.lift_picture(pixels)
	_shot_controller.measure_again()


## Shows the hole [param metres] down in the fog of its biome, without moving it: at 0 it is in its
## place (FLOW-07).
func show_sunk(metres: float) -> void:
	show_behind_menu(0.0, Vector2.ZERO, 0.0, metres)


## Shows the biome file `id` as the place around the hole, and keeps showing it as the file
## changes. No id, or an id with no file, shows the library's default biome. When nothing is
## shown yet and the file is refused, the biome the game shipped under that id shows, or the
## default one: a hole is never left with no biome.
func show_biome(id: StringName) -> void:
	var library := BiomeLibrary.new()
	var path: String = library.path_of(id)
	if path.is_empty():
		if not id.is_empty():
			push_warning("Hole: there is no biome '%s'; showing '%s'." % [id, BiomeLibrary.DEFAULT])
		path = library.path_of(BiomeLibrary.DEFAULT)
	_biome_watcher.watch(path)
	var shipped := BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY])
	for other: StringName in [id, BiomeLibrary.DEFAULT]:
		var other_path: String = shipped.path_of(other)
		if biome == null and not other_path.is_empty() and other_path != path:
			_biome_watcher.watch(other_path)


## Puts `another` model in place of the hole in play, frames it and sets the ball on its
## tee. A model without a tee or a cup can be shown, not played.
func _open(another: HoleBuild) -> void:
	if _build != null:
		remove_child(_build)
		_build.queue_free()
	_build = another
	add_child(_build)
	_environment.sun_shadow.show_hole(_build)
	_camera_rig.frame(_build.playing_bounds)
	_place_out_of_bounds()
	if _build.cup != null:
		_build.cup.ball_entered.connect(_on_cup_ball_entered.unbind(1))
		_build.cup.ball_left.connect(_on_cup_ball_left.unbind(1))
	for water: Water in _build.waters:
		water.ball_fell_in.connect(_on_water_ball_fell_in.unbind(1))
		water.reflect(_ball.shown)
	reset()
	build_changed.emit()


## Lays the sensor under the hole, its top at the model's out-of-bounds height. Its box is far
## wider than any hole and deep enough that the fastest fall never crosses it in one step.
func _place_out_of_bounds() -> void:
	var box: BoxShape3D = _out_of_bounds_shape.shape
	var center: Vector3 = _build.to_global(_build.playing_bounds.get_center())
	center.y = _build.global_position.y + _build.out_of_bounds_height - box.size.y * 0.5
	_out_of_bounds.global_position = center


## The last good biome stays; the reason goes to the log for whoever is editing the file.
func _on_biome_watcher_biome_refused(reason: String) -> void:
	push_warning("Hole: the biome file %s was refused. %s" % [_biome_watcher.path, reason])


func _on_out_of_bounds_body_entered(body: Node3D) -> void:
	if body == _ball:
		ball_fell_out.emit()


## A ball in the water is lost as one that fell out is. It gets no cutout until a reset: a level
## that failed leaves it to sink.
func _on_water_ball_fell_in() -> void:
	_cutout.is_enabled = false
	ball_fell_out.emit()


## The cup hides a ball inside it, but nobody has to follow that ball: no cutout there (SCN-07).
func _on_cup_ball_entered() -> void:
	_cutout.is_enabled = false


func _on_cup_ball_left() -> void:
	_cutout.is_enabled = true
