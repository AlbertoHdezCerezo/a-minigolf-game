class_name CourseLoop
extends Loop
## Plays a course level by level: when a level ends, the one the course says starts at once, until
## none follows and the course is finished. It can start at any of its course levels. Before the
## player has the focus it shows the level it stands at. A course that cannot go on is finished
## there, with the reason in the log. CRS-02, CRS-03, FLOW-02, ARC-25, ARC-29.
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

## The loop that plays the levels, the same one from level to level; null until a level starts.
var level_loop: LevelGameLoop:
	get:
		return nested_loop.get_active() as LevelGameLoop

var _course: Course
## Where in the course the player is.
var _playing: CourseLevel
## The id of the level in place.
var _level_in_place: StringName
var _library := LevelLibrary.new()


func _ready() -> void:
	nested_loop.add_loop(_LEVEL, _LEVEL_GAME_LOOP)
	nested_loop.finished.connect(_on_nested_loop_finished)


func _start(data: Dictionary) -> void:
	if data.has(COURSE):
		_course = data[COURSE]
	var from: CourseLevel = _course_level_to_start_at(data)
	if from == null:
		push_error("CourseLoop: there is no course, or it has no first level.")
		end(FINISHED)
		return
	_play(from)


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
	else:
		_play(next)
