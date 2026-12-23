class_name Level
extends Node3D
## One hole in play: places the course, its biome, its sun and wind, the ball, the camera,
## the shot and its HUD, and wires them. A wide sensor below the course says when the ball has
## fallen out. The hole is a scene, or a level file of tiles baked when it opens, and another
## level can take its place. No rules of its own: what the hole's status is and what happens
## next belong to LevelGameLoop. A ball in the cup gets no occlusion cutout. LVL-01, FLOW-01,
## FLOW-03, FLOW-04, SCN-05, SCN-07, SCN-08, ARC-10.

## The ball dropped below the course's out-of-bounds height (FLOW-04).
signal ball_fell_out
## The hole changed: another course is in place, with another tee and cup.
signal course_changed

## The tiles a level file is built from.
const _TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

## The hole to play, as a scene. Used when no level file is named.
@export var course_scene: PackedScene
## The hole to play, as a level file of tiles (see LevelStore). It takes the place of
## `course_scene`, and the hole shows the biome the level names.
@export_file("*.json") var level_path: String
## The place around the hole.
@export var biome: BiomeConfig
## The hole's sun and wind, the same under any biome.
@export var environment: LevelEnvironmentConfig
## The place around the hole as the id of a biome file (see BiomeLibrary), used when `biome`
## is empty. The file is watched: a change to it shows in the running game at once.
@export var biome_id: StringName

## The hole in play: made from `course_scene` or the level file at start, or the level
## last opened.
var course: Course:
	get:
		return _course
## The ball in play.
var ball: Ball:
	get:
		return _ball

## The camera that shows the hole.
var camera_rig: CameraRig:
	get:
		return _camera_rig

var _course: Course

@onready var _biome: Biome = %Biome
@onready var _environment: LevelEnvironment = %LevelEnvironment
@onready var _biome_watcher: BiomeFileWatcher = %BiomeFileWatcher
@onready var _ball: Ball = %Ball
@onready var _camera_rig: CameraRig = %CameraRig
@onready var _shot_controller: ShotController = %ShotController
@onready var _out_of_bounds: Area3D = %OutOfBounds
@onready var _out_of_bounds_shape: CollisionShape3D = %OutOfBoundsShape


func _ready() -> void:
	_biome_watcher.biome_changed.connect(apply_biome)
	_biome_watcher.biome_refused.connect(_on_biome_watcher_biome_refused)
	_out_of_bounds.body_entered.connect(_on_out_of_bounds_body_entered)
	_camera_rig.subject = _ball
	apply_environment(environment)
	if not level_path.is_empty():
		var parsed: Parsed = LevelData.store.load_from(level_path)
		if parsed.value == null:
			push_error("Level: %s is not a level. %s" % [level_path, parsed.error])
			return
		var level: LevelData = parsed.value
		open_level(level)
		return
	var made: Course = course_scene.instantiate() as Course if course_scene != null else null
	if made == null:
		push_error("Level: course_scene is not a Course: %s" % get_path())
		return
	_open(made)
	if biome == null and not biome_id.is_empty():
		show_biome(biome_id)
	else:
		apply_biome(biome)


## Plays `level`: its tiles are baked into a course that takes the place of the hole in play,
## in the biome the level names, with the ball on its tee.
func open_level(level: LevelData) -> void:
	show_biome(level.biome)
	_open(TileCourseBaker.new(_TILES).bake(level))


## Puts the ball back on the tee, at rest, drops any shot being aimed and eases the view back
## to the whole hole (FLOW-01, FLOW-03, SCN-08).
func reset() -> void:
	_shot_controller.cancel()
	_camera_rig.reset_zoom()
	if _course != null and _course.tee != null:
		_ball.place_at(_course.tee.ball_position(_ball.config.radius))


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


## Shows the biome file `id` as the place around the hole, and keeps showing it as the file
## changes. No id, or an id with no file, shows the library's default biome. When nothing is
## shown yet and the file is refused, the biome the game shipped under that id shows, or the
## default one: a hole is never left with no biome.
func show_biome(id: StringName) -> void:
	var library := BiomeLibrary.new()
	var path: String = library.path_of(id)
	if path.is_empty():
		if not id.is_empty():
			push_warning(
				"Level: there is no biome '%s'; showing '%s'." % [id, BiomeLibrary.DEFAULT]
			)
		path = library.path_of(BiomeLibrary.DEFAULT)
	biome_id = id
	_biome_watcher.watch(path)
	var shipped := BiomeLibrary.new([BiomeLibrary.SHIPPED_DIRECTORY])
	for other: StringName in [id, BiomeLibrary.DEFAULT]:
		var other_path: String = shipped.path_of(other)
		if biome == null and not other_path.is_empty() and other_path != path:
			_biome_watcher.watch(other_path)


## Puts `another` course in place of the hole in play, frames it and sets the ball on its
## tee. A course without a tee or a cup can be shown, not played.
func _open(another: Course) -> void:
	if _course != null:
		remove_child(_course)
		_course.queue_free()
	_course = another
	add_child(_course)
	_camera_rig.frame(_course.playing_bounds)
	_place_out_of_bounds()
	_ball.set_cutout_enabled(true)
	if _course.cup != null:
		_course.cup.ball_entered.connect(_on_cup_ball_entered.unbind(1))
		_course.cup.ball_left.connect(_on_cup_ball_left.unbind(1))
	reset()
	course_changed.emit()


## Lays the sensor under the hole, its top at the course's out-of-bounds height. Its box is far
## wider than any hole and deep enough that the fastest fall never crosses it in one step.
func _place_out_of_bounds() -> void:
	var box: BoxShape3D = _out_of_bounds_shape.shape
	var center: Vector3 = _course.to_global(_course.playing_bounds.get_center())
	center.y = _course.global_position.y + _course.out_of_bounds_height - box.size.y * 0.5
	_out_of_bounds.global_position = center


## The last good biome stays; the reason goes to the log for whoever is editing the file.
func _on_biome_watcher_biome_refused(reason: String) -> void:
	push_warning("Level: the biome file %s was refused. %s" % [_biome_watcher.path, reason])


func _on_out_of_bounds_body_entered(body: Node3D) -> void:
	if body == _ball:
		ball_fell_out.emit()


## The cup hides a ball inside it, but nobody has to follow that ball: no cutout there (SCN-07).
func _on_cup_ball_entered() -> void:
	_ball.set_cutout_enabled(false)


func _on_cup_ball_left() -> void:
	_ball.set_cutout_enabled(true)
