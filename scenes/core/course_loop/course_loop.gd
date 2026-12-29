class_name CourseLoop
extends Loop
## Plays a course level by level: when a level ends, its LevelTransition leads to the one the course
## says, which gets the focus once it is in place, until none follows and the course is finished. A
## level played again is there at once. It can start at any of its course levels. Before the player
## has the focus it shows the level it stands at. A course that cannot go on is finished there,
## with the reason in the log. CRS-02, CRS-03, FLOW-02, FLOW-07, ARC-25, ARC-29, ARC-34.
##
## [codeblock]
## course_loop.start({CourseLoop.COURSE: journey, CourseLoop.COURSE_LEVEL: &"stair_at_dusk"})
## [/codeblock]

## The level played at [param course_level] ended with [param result]. Sent before the next one
## starts.
signal level_ended(course_level: CourseLevel, result: LevelResult)

## How the loop ends: no level follows the last one played (CRS-03).
const FINISHED: StringName = &"finished"
## The key of the Course to play in the data the loop starts with. Without one it plays the same
## course again.
const COURSE: StringName = &"course"
## The key of the id of the course level to start at, in the data the loop starts with. Without one
## the course starts at its first.
const COURSE_LEVEL: StringName = &"course_level"

## The name of the level loop in the nested GameLoop.
const _LEVEL: StringName = &"level"
const _LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)

## How one hole gives way to the next.
@export var transition: LevelTransition
## How it does so with reduced motion.
@export var calm_transition: LevelTransition

## The loop that plays the levels, the same one from level to level; null until a level starts.
var level_loop: LevelGameLoop:
	get:
		return nested_loop.get_active() as LevelGameLoop
## Whether the change is the calm one. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced()

var _course: Course
## Where in the course the player is.
var _playing: CourseLevel
## The id of the level in place.
var _level_in_place: StringName
var _library := LevelLibrary.new()
## The transition on its way, or the last one that was; null before the first.
var _last_transition: LevelTransition


func _ready() -> void:
	nested_loop.add_loop(_LEVEL, _LEVEL_GAME_LOOP)
	nested_loop.finished.connect(_on_nested_loop_finished)
	transition.arrived.connect(_pass_focus)
	calm_transition.arrived.connect(_pass_focus)


func _start(data: Dictionary) -> void:
	_stop_transition()
	if data.has(COURSE):
		_course = data[COURSE]
	var from: CourseLevel = _course_level_to_start_at(data)
	if from == null:
		push_error("CourseLoop: there is no course, or it has no first level.")
		end(FINISHED)
		return
	_play(from)


## A course that ends on its way to a level it cannot open leaves the last one in its place.
func _end() -> void:
	_stop_transition()


func _stop_transition() -> void:
	if _last_transition:
		_last_transition.stop()
		_pass_focus()


## Nobody plays while one level gives way to the next (FLOW-07).
func _pass_focus() -> void:
	if _last_transition and _last_transition.is_under_way:
		nested_loop.has_focus = false
	else:
		super()


func _course_level_to_start_at(data: Dictionary) -> CourseLevel:
	if _course == null:
		return null
	if data.has(COURSE_LEVEL):
		var id: StringName = data[COURSE_LEVEL]
		var asked: CourseLevel = _course.find(id)
		if asked != null:
			return asked
		push_warning("CourseLoop: '%s' has no course level '%s'." % [_course.name, id])
	return _course.first()


## Starts the level of [param course_level]. The one in place is only played again: its hole stays,
## with the ball back on the tee.
func _play(course_level: CourseLevel) -> void:
	_playing = course_level
	if course_level.level == _level_in_place:
		nested_loop.start(_LEVEL)
		return
	var parsed: Parsed = _library.read(course_level.level)
	if parsed.value == null:
		push_error("CourseLoop: no level '%s'. %s" % [course_level.level, parsed.error])
		end(FINISHED)
		return
	_level_in_place = course_level.level
	nested_loop.start(_LEVEL, {LevelGameLoop.LEVEL: parsed.value})


func _on_nested_loop_finished(_outcome: StringName, data: Dictionary) -> void:
	var result: LevelResult = data[LevelGameLoop.RESULT]
	level_ended.emit(_playing, result)
	var next: CourseLevel = _course.next_after(_playing, result)
	if next == null:
		end(FINISHED)
	elif next.level == _level_in_place:
		_play(next)
	else:
		_last_transition = calm_transition if is_motion_reduced else transition
		_last_transition.go(level_loop, _play.bind(next))
		_pass_focus()
