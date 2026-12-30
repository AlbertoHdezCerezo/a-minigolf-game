class_name LevelProgress
extends RefCounted
## How far one level was played in one run of a course: the shots, the time, whether it is over,
## and where the ball lies and the best shot so far while it is not, to go on from there. What is
## kept of a level for good is its [LevelRecord]. SAVE-01, ARC-32.

## How the level stands.
enum State {
	## Neither completed nor failed yet.
	PLAYING,
	## It ended completed.
	COMPLETED,
	## It ended failed.
	FAILED,
}

## The id of the course level it is about.
var course_level: StringName
## How the level stands.
var state: State = State.PLAYING
## The shots taken.
var shots: int = 0
## The time played, in seconds.
var seconds: float = 0.0
## Where the ball last lay at rest: a place in the hole with [member hole_fingerprint].
var ball_position: Vector3 = Vector3.ZERO
## The [method HoleData.fingerprint] of the hole the ball lies in; empty before the first shot.
var hole_fingerprint: String = ""
## The shot so far whose bumps and air are worth the most; null before the first (RULE-08).
var best_shot: ShotRecording


func _init(course_level_id: StringName = &"") -> void:
	course_level = course_level_id
