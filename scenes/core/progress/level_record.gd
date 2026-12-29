class_name LevelRecord
extends RefCounted
## What is kept of a level for good, from any game mode: its three best results, and whether it was
## unlocked. A level that was never played has no record. Its [member store] saves it. SAVE-02,
## MODE-04, ARC-32.

## The most results that are kept.
const MAX_RESULTS: int = 3

## Where records are kept on the disk.
static var store := LevelRecordStore.new()

## The best results, the best first: fewest shots, then shortest time. Empty while the level was
## played but never completed.
var best: Array[LevelResult] = []
## Whether the level was completed in the Journey, which opens it for good if it is a locked one.
var is_unlocked: bool = false


## Puts [param result] among the best ones, if it is one of them. One like another goes after it.
## A failed level gives no result.
func add(result: LevelResult) -> void:
	if not result.is_completed:
		return
	var place: int = 0
	while place < best.size() and not _is_better(result, best[place]):
		place += 1
	best.insert(place, result)
	if best.size() > MAX_RESULTS:
		best.resize(MAX_RESULTS)


static func _is_better(result: LevelResult, other: LevelResult) -> bool:
	if result.shots != other.shots:
		return result.shots < other.shots
	return result.seconds < other.seconds
