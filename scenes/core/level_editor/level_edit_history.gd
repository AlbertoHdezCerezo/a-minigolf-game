class_name LevelEditHistory
extends RefCounted
## The one path every change to an open level takes, and its undo and redo. A tool, the
## keyboard or a text command never writes to the level itself: it hands a [LevelCommand] over
## here. The commands run until the next [method commit] are one step, however many cells
## they touch, so a drag undoes at once. EDIT-03, EDIT-19.
##
## [codeblock]
## history.run(LevelCommandLibrary.place_tile(0, cell, tile))
## history.commit()    # the gesture is over; nothing is kept when it changed nothing
## history.undo()
## [/codeblock]

## The level or the steps that can be undone or done again changed.
signal changed

## The most steps that can be undone: older ones are forgotten.
const LIMIT: int = 200

var _level: LevelData
## The command each step is known by: the first that changed something in it.
var _steps: Array[LevelCommand] = []
## A copy of the level before the first step and after each one.
var _states: Array[LevelData] = []
## Which of the states the level is in: how many of the steps are done.
var _current: int = 0
## The command the step still open is known by.
var _open_step: LevelCommand


func _init(level: LevelData) -> void:
	_level = level
	_states.append(level.copy())


## Makes the change of [param command].
func run(command: LevelCommand) -> void:
	if not _is_step_open():
		_open_step = command
	command.run(_level)
	changed.emit()


## Closes the step: the commands run since the last one are undone together.
func commit() -> void:
	if not _is_step_open():
		return
	_steps.resize(_current)
	_steps.append(_open_step)
	_states.resize(_current + 1)
	_states.append(_level.copy())
	if _steps.size() > LIMIT:
		_steps.pop_front()
		_states.pop_front()
	_current = _steps.size()
	changed.emit()


## Calls off the step still open: the level is as it was before it, and nothing is kept.
func cancel() -> void:
	if _is_step_open():
		_go_to(_current)


## Takes the last step back. A step still open is closed first, so it is the one undone.
func undo() -> void:
	commit()
	if _current > 0:
		_go_to(_current - 1)


## Does again the step last taken back.
func redo() -> void:
	commit()
	if _current < _steps.size():
		_go_to(_current + 1)


## Returns the command that names the step [method undo] would take back, or null when there
## is none.
func command_to_undo() -> LevelCommand:
	if _is_step_open():
		return _open_step
	return _steps[_current - 1] if _current > 0 else null


## Returns the command that names the step [method redo] would do again, or null when there
## is none.
func command_to_redo() -> LevelCommand:
	if _is_step_open() or _current == _steps.size():
		return null
	return _steps[_current]


## Whether the level changed since the last step was closed.
func _is_step_open() -> bool:
	return not _level.equals(_states[_current])


func _go_to(state: int) -> void:
	_current = state
	_level.copy_from(_states[state])
	changed.emit()
