class_name FeedbackCue
extends RefCounted
## What happened, for whatever answers it: to what, against what, where, which way and how
## fast. Every channel of a feedback event gets the same cue and takes from it what it
## needs. ARC-18.

## What it happened to: the thing that gives the feedback.
var subject: Node3D = null
## What was touched, for what it is made of. Null when nothing was. It may be freed later:
## check `is_instance_valid()` on a kept cue.
var other: Object = null
## Where it happened.
var point: Vector3 = Vector3.ZERO
## Which way: off the surface for a contact, where the thing goes for a launch.
var direction: Vector3 = Vector3.UP
## How fast the two met, in m/s, or how fast the thing was sent off.
var speed: float = 0.0


## The cue of a contact of `collided` with another body: at the contact's point, off the
## surface, at the speed into it, against what was touched.
static func from_collision(collided: Node3D, collision: Collision3D) -> FeedbackCue:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.subject = collided
	feedback_cue.other = collision.collider
	feedback_cue.point = collision.point
	feedback_cue.direction = collision.normal
	feedback_cue.speed = collision.speed
	return feedback_cue


## The cue of `launched` sent off with `velocity`: where it is, the way it goes, as fast as
## it goes.
static func from_launch(launched: Node3D, velocity: Vector3) -> FeedbackCue:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.subject = launched
	feedback_cue.point = launched.global_position
	feedback_cue.direction = velocity.normalized()
	feedback_cue.speed = velocity.length()
	return feedback_cue
