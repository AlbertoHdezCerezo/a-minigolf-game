class_name WaterFeedback
extends Feedback
## What the water gives back when something falls into it: the rings and the swell of a
## splash, the thing seen sinking and the sound of it. The fall is an event of this scene,
## and the event's children are what answers it. The water only says what fell in and how;
## a new answer is one more child of the event here.

## The surface of the water: what the splash shows on. Set by the water's scene.
@export var surface: MeshInstance3D
## The ball the water's mirror shows under the water. Set by the water's scene.
@export var sunk: MeshInstance3D

## The height of the water, in the hole: where what sinks goes under. Set by the water.
var water_height: float = 0.0:
	set(value):
		water_height = value
		if is_node_ready():
			_sinking.water_height = value

@onready var _fall: FeedbackEvent = %Fall
@onready var _rings: WaterRingsFeedbackChannel = %Rings
@onready var _sinking: WaterSinkFeedbackChannel = %Sinking


func _ready() -> void:
	super()
	_rings.surface = surface
	_sinking.sunk = sunk
	_sinking.water_height = water_height


## The ball [param fallen] fell into the water, moving at [param velocity] of the world.
func fall_in(fallen: Ball, velocity: Vector3) -> void:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.subject = subject
	feedback_cue.other = fallen
	feedback_cue.point = fallen.global_position
	feedback_cue.direction = velocity.normalized()
	feedback_cue.speed = velocity.length()
	_fall.play(feedback_cue)
