class_name BallFeedback
extends Feedback
## What the ball gives back for what happens to it: it rolls, hits a wall, lands, is shot
## and is ready to be hit again. Each is an event of this scene, and the event's children
## are what answers it: a sound, the wall hit's sparks, the ready pulse. The ball only says
## what happened; a new answer is one more child of an event here. BALL-06, BALL-07,
## BALL-09, ARC-09, ARC-18.

## The ball's mesh: what the ready pulse swells. Set by the ball's scene.
@export var ball_mesh: MeshInstance3D

## The ball's radius: how big the ready pulse is. Set by the ball.
var ball_radius: float = 0.0:
	set(value):
		ball_radius = value
		if is_node_ready():
			_ready_pulse.ball_radius = value

## The roll's cue, kept and played anew every step: nothing is made while the ball rolls.
var _roll_feedback_cue: FeedbackCue = FeedbackCue.new()

@onready var _roll: FeedbackEvent = %Roll
@onready var _wall_hit: FeedbackEvent = %WallHit
@onready var _landing: FeedbackEvent = %Landing
@onready var _shot: FeedbackEvent = %Shot
@onready var _readiness: FeedbackEvent = %Ready
@onready var _ready_pulse: BallReadyPulseFeedbackChannel = %ReadyPulse


func _ready() -> void:
	super()
	_ready_pulse.ball_mesh = ball_mesh
	_ready_pulse.ball_radius = ball_radius


## The ball hit a wall. Connected to the ball's `wall_hit`.
func hit_wall(collision: Collision3D) -> void:
	_wall_hit.play(FeedbackCue.from_collision(subject, collision))


## The ball landed after a flight. Connected to the ball's `landed`.
func land(collision: Collision3D) -> void:
	_landing.play(FeedbackCue.from_collision(subject, collision))


## The putter sent the ball off with `velocity`. Connected to the ball's `shot_taken`.
func shoot(velocity: Vector3) -> void:
	_shot.play(FeedbackCue.from_launch(subject, velocity))


## The ball is on `ground`, the body it stands on. Called every physics step the ball is on
## the ground. The cue says only what the ball is on: the roll's sound follows how fast the
## two rub, which their sound sources tell.
func roll_on(ground: Object) -> void:
	_roll_feedback_cue.subject = subject
	_roll_feedback_cue.other = ground
	_roll.play(_roll_feedback_cue)


## The ball is off the ground. Called every physics step the ball is in the air.
func leave_ground() -> void:
	_roll.stop()


## The ball can be hit again. Called by the ball when it is told to show it.
func become_ready() -> void:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.subject = subject
	feedback_cue.point = subject.global_position
	_readiness.play(feedback_cue)


## The ball is no longer waiting to be hit: it was shot, rolled off or was put down.
func stop_being_ready() -> void:
	_readiness.stop()
