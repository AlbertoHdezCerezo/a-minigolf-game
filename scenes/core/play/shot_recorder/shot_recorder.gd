class_name ShotRecorder
extends Node
## Remembers each shot of a ball: it listens to what the ball says, and writes down a
## ShotRecording from the moment it is shot until it rests. A ball picked up on its way, as one that
## was lost, leaves no recording. A held ball is waited for. A shot can be cut short, and is then
## sent as far as it got. It knows nothing of points or screens. RULE-08, RULE-09, ARC-39.

## The shot came to its end, with [param recording] as all that happened in it. Sent from inside the
## physics step.
signal shot_recorded(recording: ShotRecording)

## The ball it listens to.
@export var ball: Ball:
	set(value):
		_listen_to(ball, false)
		ball = value
		_listen_to(ball, true)
## The cup of the hole, whose sides are no walls. Null when there is none.
@export var cup: Cup
## Every how many physics steps the way of the ball is written down.
@export_range(1, 30, 1, "suffix:steps") var steps_per_point: int = 3
## Hits closer together than this are one bump, as in a corner.
@export_range(0.0, 1.0, 0.01, "suffix:s") var bump_gap: float = 0.1
## A shorter flight is only a hop, and is left out.
@export_range(0.0, 1.0, 0.01, "suffix:s") var shortest_flight: float = 0.2

## The shot under way, as far as it got, or the last one; null before the first.
var _recording: ShotRecording
var _is_recording: bool = false
var _steps: int = 0
var _last_hit: float = -INF
## When the ball left the ground, or below zero while it is on it.
var _left_ground_at: float = -1.0


func _ready() -> void:
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if ball.is_held:
		return
	if ball.is_at_rest:
		# At rest without having come to rest: it was put down somewhere else.
		clear()
		return
	_steps += 1
	_follow_flight()
	if _steps % steps_per_point == 0:
		_add_point()


## Ends the shot under way where the ball is, and sends it as far as it got, as when a limit ends
## the level while the ball still rolls (RULE-09). Without a shot under way it does nothing.
func cut_short() -> void:
	if _is_recording:
		_end_shot()


## Drops the shot under way: it leaves no recording.
func clear() -> void:
	_stop()
	_recording = null


func _listen_to(source: Ball, is_listening: bool) -> void:
	if source == null:
		return
	var answers: Dictionary[Signal, Callable] = {
		source.shot_taken: _on_ball_shot_taken,
		source.wall_hit: _on_ball_wall_hit,
		source.came_to_rest: _on_ball_came_to_rest,
	}
	for event: Signal in answers:
		if is_listening:
			event.connect(answers[event])
		elif event.is_connected(answers[event]):
			event.disconnect(answers[event])


func _follow_flight() -> void:
	if ball.is_grounded == (_left_ground_at < 0.0):
		return
	if not ball.is_grounded:
		_left_ground_at = _seconds()
		_add_point()
		return
	var duration: float = _seconds() - _left_ground_at
	if duration >= shortest_flight or is_equal_approx(duration, shortest_flight):
		_add_point()
		_recording.flights.append(ShotFlight.new(_left_ground_at, duration, ball.global_position))
	_left_ground_at = -1.0


func _add_point() -> void:
	_recording.add_point(_seconds(), ball.global_position)


## Whether the ball is over the cup or in it, as when it knocks on its far side.
func _is_in_the_cup() -> bool:
	if cup == null:
		return false
	var place: Vector3 = cup.to_local(ball.global_position)
	return Vector2(place.x, place.z).length() < cup.radius and absf(place.y) < cup.depth


## Counted in steps, so a long frame changes nothing.
func _seconds() -> float:
	return _steps * get_physics_process_delta_time()


func _on_ball_shot_taken(_velocity: Vector3) -> void:
	_recording = ShotRecording.new()
	_is_recording = true
	_steps = 0
	_last_hit = -INF
	_left_ground_at = -1.0
	_add_point()
	set_physics_process(true)


func _on_ball_wall_hit(collision: Collision3D) -> void:
	if not _is_recording or _is_in_the_cup():
		return
	var seconds: float = _seconds()
	_add_point()
	var since: float = seconds - _last_hit
	if since >= bump_gap or is_equal_approx(since, bump_gap):
		_recording.bumps.append(ShotBump.new(seconds, ball.global_position, collision.normal))
	_last_hit = seconds


## A ball that rolled off by itself was not shot, and leaves nothing.
func _on_ball_came_to_rest() -> void:
	if not _is_recording:
		return
	_end_shot()


func _end_shot() -> void:
	_add_point()
	_stop()
	shot_recorded.emit(_recording)


func _stop() -> void:
	_is_recording = false
	set_physics_process(false)
