class_name LevelListing
extends RefCounted
## A level as Single Hole offers it, with what is kept of it: whether it is new, played or still
## locked, and its best results. FRONT-04, MODE-04, SAVE-02.

enum State {
	## Open, and not played yet.
	NEW,
	## It ended at least once, also when it was failed.
	PLAYED,
	## To be completed in the Journey first.
	LOCKED,
}

var level: Level
## What is kept of the level; null when it was never played.
var record: LevelRecord
## How the player stands with it.
var state: State:
	get:
		if level.is_locked and (record == null or not record.is_unlocked):
			return State.LOCKED
		return State.NEW if record == null else State.PLAYED
## Its best results, the best first. Empty when it was never completed.
var best: Array[LevelResult]:
	get:
		return record.best if record != null else [] as Array[LevelResult]


func _init(listed: Level, its_record: LevelRecord = null) -> void:
	level = listed
	record = its_record


## Whether it can be played.
func is_open() -> bool:
	return state != State.LOCKED
