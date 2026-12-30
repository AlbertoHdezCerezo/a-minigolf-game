@abstract class_name LevelTransition
extends Node
## Takes the game from one level to the next: the hole in place leaves, the level changes while
## there is nothing to see, and the next hole arrives. It is the base of the library of transitions
## in this folder. It keeps the order and the time; each kind only says how a hole leaves and how
## the next one arrives, on the tween it is given, so a new kind is one class, and a node in the
## scene of the CourseLoop. The next hole arrives without its ball, and the level introduces itself
## meanwhile, by the same clock: its name, its limits, the fall of its ball and its HUD. RULE-07,
## FLOW-07, ARC-34.
##
## [codeblock]
## transition.arrived.connect(give_the_focus)
## transition.go(level_loop, open_the_next_level)
## [/codeblock]

## The next hole is in its place, with its ball on the tee.
signal arrived

## The most a frame counts for, in seconds: after a long one, as when a hole is built, the
## movement goes on from where it was instead of jumping.
const _LONGEST_STEP: float = 0.05

## The picture that hides the change.
@export var snapshot: LevelSnapshot
## How many times faster the rest goes by once the player hurries it.
@export_range(1.0, 20.0, 0.5) var hurried_pace: float = 3.0

## Whether it is on its way from one level to the next.
var is_under_way: bool = false

## The loop whose level changes.
var _level_loop: LevelGameLoop
var _tween: Tween
## How many times faster than usual it goes.
var _pace: float = 1.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_tween.custom_step(minf(delta, _LONGEST_STEP) * _pace)


## Takes [param level_loop] to its next level, which [param change] puts in place. It says
## [signal arrived] at the end, unless it is stopped before, also by the change itself.
func go(level_loop: LevelGameLoop, change: Callable) -> void:
	stop()
	_level_loop = level_loop
	is_under_way = true
	_pace = 1.0
	_start_tween()
	_leave(_tween)
	_tween.tween_callback(_change_level.bind(change))


## The player need not wait: what is left goes by faster.
func hurry() -> void:
	_pace = hurried_pace


## Ends it where it is: the level in place is there at once.
func stop() -> void:
	if not is_under_way:
		return
	is_under_way = false
	_tween.kill()
	set_process(false)
	snapshot.opacity = 0.0
	_settle()
	_level_loop.end_introduction()


## Adds to [param tween] how the hole in place leaves, with its HUD.
@abstract func _leave(tween: Tween) -> void

## Adds to [param tween] how the next hole arrives, and how the picture that covers it fades out.
@abstract func _arrive(tween: Tween) -> void


## Puts the hole back in its place, for a kind that moves it.
func _settle() -> void:
	pass


## Its own _process moves the tween, so a long frame cannot make it jump.
func _start_tween() -> void:
	_tween = create_tween()
	_tween.pause()
	set_process(true)


func _change_level(change: Callable) -> void:
	snapshot.cover(_level_loop.hole)
	change.call()
	# A level that cannot be opened ends the course, which stops this.
	if not is_under_way:
		return
	_level_loop.show_introduction(0.0)
	var arrival: Tween = create_tween()
	_arrive(arrival)
	var time: float = _level_loop.introduction_time
	_start_tween()
	_tween.tween_subtween(arrival)
	_tween.parallel().tween_method(_level_loop.show_introduction, 0.0, time, time)
	_tween.tween_callback(_finish)


func _finish() -> void:
	stop()
	_level_loop.hole.ball.show_ready()
	arrived.emit()
