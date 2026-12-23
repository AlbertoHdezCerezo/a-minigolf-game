class_name LevelEditHistory
extends RefCounted
## The edits made to a level, in order, with a place in them: undo steps back, redo steps
## forward, and a new edit after an undo drops the edits that were taken back. It also knows
## whether the level is as it was when it was last saved.

## An edit was added, taken back or done again, the history was cleared or the level saved.
signal changed

## The most edits kept: older ones are dropped, and can no longer be undone.
const LIMIT: int = 200

var _edits: Array[LevelEdit] = []
## How many of the edits are done: the next undo takes back the one before this place.
var _done: int = 0
## The place the level was saved at, or -1 when that place can no longer be reached.
var _saved_at: int = 0


## Adds [param edit], already made, as the last one. An edit that changed nothing is not kept.
func push(edit: LevelEdit) -> void:
	if edit == null or edit.is_empty():
		return
	if _saved_at > _done:
		_saved_at = -1
	_edits.resize(_done)
	_edits.append(edit)
	_done += 1
	if _edits.size() > LIMIT:
		_edits.pop_front()
		_done -= 1
		_saved_at = maxi(_saved_at - 1, -1)
	changed.emit()


## Takes the last edit back. Returns it, or null when there is none.
func undo() -> LevelEdit:
	if not can_undo():
		return null
	_done -= 1
	_edits[_done].revert()
	changed.emit()
	return _edits[_done]


## Does again the edit last taken back. Returns it, or null when there is none.
func redo() -> LevelEdit:
	if not can_redo():
		return null
	_edits[_done].apply()
	_done += 1
	changed.emit()
	return _edits[_done - 1]


## Whether there is an edit to take back.
func can_undo() -> bool:
	return _done > 0


## Whether an edit was taken back and can be done again.
func can_redo() -> bool:
	return _done < _edits.size()


## What the next undo takes back, or an empty text.
func undo_label() -> String:
	return _edits[_done - 1].label if can_undo() else ""


## What the next redo does again, or an empty text.
func redo_label() -> String:
	return _edits[_done].label if can_redo() else ""


## Forgets every edit: for another level, which starts as saved.
func clear() -> void:
	_edits.clear()
	_done = 0
	_saved_at = 0
	changed.emit()


## The level was saved as it is now.
func mark_saved() -> void:
	_saved_at = _done
	changed.emit()


## Whether the level is as it was when it was last saved.
func is_saved() -> bool:
	return _saved_at == _done
