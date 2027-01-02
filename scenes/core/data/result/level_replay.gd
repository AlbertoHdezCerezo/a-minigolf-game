class_name LevelReplay
extends RefCounted
## Where the ball went in a level: every shot that counts, in order, and the hole it was played
## on. It is moved along, never simulated, and says nothing of what the play was worth. One with
## fewer shots than its result counts is not whole. RULE-09, ARC-41.

## The most shots of a replay that is kept, and the most places of the ball in them: it is saved
## each time the ball stops, which must stay quick, and sent with a result (SAVE-01, ARC-43).
const MAX_SHOTS: int = 50
const MAX_POINTS: int = 8192

## The [method HoleData.fingerprint] of the hole it was played on.
var hole_fingerprint: String
## The shots, in the order they were played.
var shots: Array[ShotRecording] = []


func _init(fingerprint: String = "") -> void:
	hole_fingerprint = fingerprint


## Returns another replay of the same shots, which grows apart from this one.
func copy() -> LevelReplay:
	var other := LevelReplay.new(hole_fingerprint)
	other.shots = shots.duplicate()
	return other


## Returns how many places of the ball its shots hold together.
func point_count() -> int:
	var count: int = 0
	for shot: ShotRecording in shots:
		count += shot.points.size()
	return count


## Whether it is short enough to be saved or sent.
func can_be_kept() -> bool:
	return shots.size() <= MAX_SHOTS and point_count() <= MAX_POINTS
