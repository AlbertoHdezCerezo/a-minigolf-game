class_name CourseLoop
extends Loop
## Plays a course level by level: when a level ends, its ResultLoop shows how it went, and the
## player goes on, plays it again or leaves. A LevelTransition leads to the level the course says
## follows, which gets the focus once it is in place; left where none follows, the course is
## finished. A press hurries that way. A level played again is there at once, and one that was
## completed stays completed: the way on stays open. It can start at any of its course levels.
## Started over a level in place, it fades from that one to the new one, which can be played at
## once. Before the player has the focus it shows the level it stands at. It says how that level
## stands each time the ball lies ready for another shot, and can go on from there. A level that is
## left ends the course, and nothing is said of how it went. A course that cannot go on is finished
## there, with the reason in the log. CRS-02, CRS-03, FLOW-02, FLOW-06, FLOW-07, FLOW-08, FRONT-05,
## SAVE-01, ARC-25, ARC-29, ARC-34, ARC-40.
##
## [codeblock]
## course_loop.start({CourseLoop.COURSE: journey, CourseLoop.COURSE_LEVEL: &"stair_at_dusk"})
## [/codeblock]

## The level played at [param course_level] ended with [param result]. Sent before the result shows.
signal level_ended(course_level: CourseLevel, result: LevelResult)
## The level at [param course_level], which was over, was played again and ended with
## [param result]. The course goes on from [param way_on], this result or an earlier one.
signal level_replayed(course_level: CourseLevel, result: LevelResult, way_on: LevelResult)
## The ball lies ready for the next shot at [param course_level], which now stands as
## [param progress] says. Not sent for a level that was over and is played again.
signal level_progressed(course_level: CourseLevel, progress: LevelProgress)

## How the loop ends: no level follows the last one played (CRS-03).
const FINISHED: StringName = &"finished"
## How the loop ends: the player left the level (FLOW-06).
const LEFT: StringName = &"left"
## The key of the Course to play in the data the loop starts with. Without one it plays the same
## course again.
const COURSE: StringName = &"course"
## The key of the id of the course level to start at, in the data the loop starts with. Without one
## the course starts at its first.
const COURSE_LEVEL: StringName = &"course_level"
## The key of the LevelProgress to go on from at the course level it starts at, in the data the loop
## starts with. Without one that level starts from its tee.
const LEVEL_PROGRESS: StringName = &"level_progress"
## The key of the NotebookData the levels end on, in the data the loop starts with. Without one it
## stays the same.
const NOTEBOOK: StringName = &"notebook"

## The key of whether the player left from the result of a level, in the data the loop ends with:
## its notebook is still open then.
const IS_FROM_RESULT: StringName = &"is_from_result"

## The name of the level loop in the nested GameLoop.
const _LEVEL: StringName = &"level"
const _LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)

## How one hole gives way to the next.
@export var transition: LevelTransition
## How it does so with reduced motion.
@export var calm_transition: LevelTransition
## The picture of the level in place, which fades out over the one the loop starts at.
@export var snapshot: LevelSnapshot
## How long that picture takes to fade out.
@export_range(0.01, 2.0, 0.01, "suffix:s") var start_fade_time: float = 0.35

## How far up the hole slides at the end of a level, to leave room for the notebook (FRONT-05).
@export_range(0.0, 300.0, 1.0, "suffix:px") var result_lift: float = 138.0
## How much of that way the hole has gone when the HUD has left: it is gone before the notebook
## shows, and comes back after it.
@export_range(0.05, 1.0, 0.05) var result_hud_share: float = 0.25

## The loop that plays the levels, the same one from level to level; null until a level starts.
var level_loop: LevelGameLoop:
	get:
		return nested_loop.get_active() as LevelGameLoop
## The course in place, played or not; null until one starts.
var course: Course:
	get:
		return _course
## Whether the change is the calm one, and the introduction and the end of a level too. The device
## says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced():
	set(value):
		is_motion_reduced = value
		if _result:
			_result.is_motion_reduced = value
		if level_loop:
			level_loop.is_motion_reduced = value

## Where the records of the levels are, for each level to show its own when it is paused. Null for
## none (FLOW-09).
var records: Progress

var _course: Course
## Where in the course the player is.
var _playing: CourseLevel
## The id of the level in place.
var _level_in_place: StringName
## The result the course goes on from once the level in place is over; null until it is. Playing it
## again takes nothing of it away (CRS-03).
var _way_on: LevelResult
## Whether the HUD comes back as the notebook leaves. It does not before another level or the menu.
var _is_hud_coming_back: bool = true
## Whether the player left from the last result.
var _is_left: bool = false
var _library := LevelLibrary.new()
## The transition on its way, or the last one that was; null before the first.
var _last_transition: LevelTransition

## What shows how a level ended.
@onready var _result: ResultLoop = %ResultLoop


func _ready() -> void:
	nested_loop.add_loop(_LEVEL, _LEVEL_GAME_LOOP)
	nested_loop.loop_changed.connect(_on_nested_loop_loop_changed)
	nested_loop.finished.connect(_on_nested_loop_finished)
	transition.arrived.connect(_pass_focus)
	calm_transition.arrived.connect(_pass_focus)
	_result.is_motion_reduced = is_motion_reduced
	_result.presence_changed.connect(_on_result_presence_changed)
	_result.ended.connect(_on_result_ended.unbind(1))
	(controller as CourseController).hurry_requested.connect(_hurry)


func _start(data: Dictionary) -> void:
	_stop_transition()
	_result.end(ResultLoop.CLOSED)
	_pass_focus()
	_way_on = null
	if data.has(COURSE):
		_course = data[COURSE]
	if data.has(NOTEBOOK):
		_result.notebook = data[NOTEBOOK]
	var from: CourseLevel = _course_level_to_start_at(data)
	if from == null:
		push_error("CourseLoop: there is no course, or it has no first level.")
		end(FINISHED)
		return
	var progress: LevelProgress = data.get(LEVEL_PROGRESS)
	if level_loop == null:
		_play(from, progress)
		return
	snapshot.cover(level_loop.hole)
	snapshot.fade_out(start_fade_time)
	_play(from, progress)


## A course that ends on its way to a level it cannot open leaves the last one in its place.
func _end() -> void:
	_stop_transition()


func _stop_transition() -> void:
	if _last_transition:
		_last_transition.stop()
		_pass_focus()


## The player hurries the way to the next level.
func _hurry() -> void:
	_last_transition.hurry()


## Nobody plays while the result of a level shows, nor while one level gives way to the next, which
## a press only hurries (FLOW-07).
func _pass_focus() -> void:
	if _result:
		_result.has_focus = has_focus and _result.is_running
	if _last_transition and _last_transition.is_under_way:
		nested_loop.has_focus = false
		controller.enabled = has_focus
	elif _result and _result.is_running:
		nested_loop.has_focus = false
		controller.enabled = false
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
## with the ball back on the tee. With [param progress] of this course level it goes on from there.
func _play(course_level: CourseLevel, progress: LevelProgress = null) -> void:
	_playing = course_level
	var data: Dictionary = {}
	if progress != null and progress.course_level == course_level.id:
		data[LevelGameLoop.PROGRESS] = progress
	if records != null:
		data[LevelGameLoop.RECORD] = records.of_level(course_level.level)
	if course_level.level == _level_in_place:
		nested_loop.start(_LEVEL, data)
		return
	var parsed: Parsed = _library.read(course_level.level)
	if parsed.value == null:
		push_error("CourseLoop: no level '%s'. %s" % [course_level.level, parsed.error])
		end(FINISHED)
		return
	_level_in_place = course_level.level
	data[LevelGameLoop.LEVEL] = parsed.value
	nested_loop.start(_LEVEL, data)


## The level loop is in place: what it says of the level is said of where the course is.
func _on_nested_loop_loop_changed(_loop: Loop) -> void:
	level_loop.is_motion_reduced = is_motion_reduced
	level_loop.progressed.connect(
		func(progress: LevelProgress) -> void:
			if _way_on == null:
				level_progressed.emit(_playing, progress)
	)


func _on_nested_loop_finished(outcome: StringName, data: Dictionary) -> void:
	if outcome == LevelGameLoop.LEFT:
		end(LEFT)
		return
	var result: LevelResult = data[LevelGameLoop.RESULT]
	var record: LevelRecord = records.of_level(_playing.level) if records != null else null
	# Asked before the result is among the best ones.
	var is_new_best: bool = record != null and record.is_beaten_by(result)
	_keep(result)
	_is_hud_coming_back = true
	_is_left = false
	(
		_result
		. start(
			{
				ResultLoop.SCORE: data.get(LevelGameLoop.SCORE),
				ResultLoop.SHOT: data.get(LevelGameLoop.SHOT),
				ResultLoop.FAILED_WORDS: data.get(LevelGameLoop.FAILED_WORDS, ""),
				ResultLoop.IS_NEW_BEST: is_new_best,
				ResultLoop.HAS_NEXT: _next() != null,
			}
		)
	)
	_pass_focus()


## Says how the level ended, before the player is asked: a game closed there loses nothing.
func _keep(result: LevelResult) -> void:
	if _way_on != null:
		_way_on = _course.result_to_go_on_from(_playing, _way_on, result)
		level_replayed.emit(_playing, result, _way_on)
		return
	if _course.next_after(_playing, result) != _playing:
		_way_on = result
	level_ended.emit(_playing, result)


## Returns the course level that follows the one in place, or null: none does, or it is not over.
func _next() -> CourseLevel:
	return _course.next_after(_playing, _way_on) if _way_on != null else null


## The hole makes room for the notebook, and the HUD leaves meanwhile.
func _on_result_presence_changed(presence: float) -> void:
	if level_loop == null:
		return
	# Paused as the notebook goes down, the hole makes room for the pause. Left, it goes from where it
	# is: whoever brings the menu back takes it there (FLOW-08).
	if not level_loop.hole.is_held and not _is_left:
		level_loop.hole.lift_picture(0.0 if is_motion_reduced else presence * result_lift)
	if _is_hud_coming_back:
		level_loop.show_hud(clampf(1.0 - presence / result_hud_share, 0.0, 1.0))


func _on_result_ended(outcome: StringName) -> void:
	_is_hud_coming_back = outcome == ResultLoop.RETRY or outcome == ResultLoop.CLOSED
	_is_left = outcome == ResultLoop.LEFT
	match outcome:
		ResultLoop.NEXT:
			_go_on_to(_next())
		ResultLoop.RETRY:
			_play(_playing)
			_pass_focus()
		ResultLoop.LEFT:
			var is_over: bool = _way_on != null and _next() == null
			end(FINISHED if is_over else LEFT, {IS_FROM_RESULT: true})


func _go_on_to(next: CourseLevel) -> void:
	_way_on = null
	if next.level == _level_in_place:
		_is_hud_coming_back = true
		_play(next)
	else:
		_last_transition = calm_transition if is_motion_reduced else transition
		_last_transition.go(level_loop, _play.bind(next))
	_pass_focus()
