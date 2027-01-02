class_name LevelProgress
extends RefCounted
## How the level being played in a run of a course stands: the shots, the time, where the ball
## lies and the replay so far, to go on from there. It changes each time the ball stops, and stays
## on the device. What is kept of a level for good is its [LevelRecord]. SAVE-01, ARC-32, ARC-41.

## The id of the course level it is about.
var course_level: StringName
## The shots taken.
var shots: int = 0
## The time played, in seconds.
var seconds: float = 0.0
## Where the ball last lay at rest: a place in the hole of [member replay].
var ball_position: Vector3 = Vector3.ZERO
## The shots so far, and the hole they were played on; null before the first (RULE-09).
var replay: LevelReplay


func _init(course_level_id: StringName = &"") -> void:
	course_level = course_level_id
