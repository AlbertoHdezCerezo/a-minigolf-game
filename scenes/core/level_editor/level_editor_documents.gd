class_name LevelEditorDocuments
extends RefCounted
## The editor's levels as files: which file the level being edited is in, saving it, and
## what the levels window asks for, which is opening, starting, copying and deleting
## levels. Before a level with changes not yet saved is left, the person is asked what to
## do with them.

## The levels window is about to show.
signal window_shown
## The level could not be saved, for [param reason].
signal save_failed(reason: String)

## Where the levels are kept.
var store: LevelStore = LevelStore.new()
## The file of the level being edited, or empty for one that was never saved.
var path: String

var _session: LevelEditorSession
var _window: LevelEditorLevelsWindow
## What waits for the answer about the changes not yet saved, or an empty Callable.
var _after_answer: Callable
# Whether the levels window was opened only to ask: it closes again on Cancel.
var _is_open_to_ask: bool = false


func _init(session: LevelEditorSession) -> void:
	_session = session


## Works with [param window], the levels window of the editor.
func show_in(window: LevelEditorLevelsWindow) -> void:
	_window = window
	window.open_requested.connect(open_level)
	window.new_requested.connect(new_level)
	window.duplicate_requested.connect(duplicate_level)
	window.delete_requested.connect(delete_level)
	window.unsaved_answered.connect(_on_unsaved_answered)
	window.closed.connect(_on_window_closed)


## Opens the levels window on every level of the store.
func show_levels() -> void:
	window_shown.emit()
	_window.open_window(_listed(), _session.tileset, path, not _session.history.is_saved())


## Opens the level in the file at [param level_path] in place of the one being edited,
## after asking about changes not yet saved.
func open_level(level_path: String) -> void:
	leave(open_file.bind(level_path))


## Starts an empty level under a name no level has, after asking about changes not yet
## saved. It is in no file until it is saved.
func new_level() -> void:
	leave(open_new)


## Saves a copy of the level in the file at [param level_path] under a name of its own.
func duplicate_level(level_path: String) -> void:
	store.duplicate(level_path)
	_window.show_levels(_listed(), _session.tileset, path, not _session.history.is_saved())


## Deletes the level file at [param level_path]: one of the person's own, and not the one
## being edited.
func delete_level(level_path: String) -> void:
	if level_path != path:
		store.delete(level_path)
	_window.show_levels(_listed(), _session.tileset, path, not _session.history.is_saved())


## Saves the level being edited in the file named after it, whether or not it can be
## played yet. A name that leads to the file of another level is refused, so no level is
## lost to a rename: ERR_ALREADY_EXISTS.
func save() -> Error:
	var error: Error = store.save(_session.level, path)
	if error == OK:
		path = store.path_of(_session.level.name)
		_session.history.mark_saved()
	else:
		save_failed.emit(LevelStore.reason_of(error))
	return error


## Does [param what] at once when nothing would be lost. When the level has changes not
## yet saved it asks first, in the levels window, and does it after Save or Discard.
func leave(what: Callable) -> void:
	if _session.history.is_saved():
		what.call()
		return
	_is_open_to_ask = not _window.visible
	if _is_open_to_ask:
		show_levels()
	_after_answer = what
	_window.ask_about_unsaved(_session.level.name)


## Opens the level in the file at [param level_path] at once. Returns false, and leaves
## the level being edited, when the file is not a level.
func open_file(level_path: String) -> bool:
	var file: LevelFile = LevelFile.read(level_path)
	if file.level == null:
		push_error("LevelEditorDocuments: %s is not a level. %s" % [level_path, file.error])
		return false
	open(file.level, level_path)
	return true


## Puts [param level], read from the file at [param level_path], in place of the one being
## edited, at once. An empty path is a level in no file yet.
func open(level: LevelData, level_path: String) -> void:
	# The file is known before the session says the level is another one.
	path = level_path
	_session.open(level)
	_close_window()


## Starts an empty level called [param level_name], or by a name no level has, at once. It
## is in no file until it is saved.
func open_new(level_name: String = "") -> void:
	var level := LevelData.new()
	level.name = level_name if not level_name.is_empty() else store.free_name()
	level.biome = BiomeLibrary.DEFAULT
	open(level, "")


## Saves a copy of the level being edited in the file at [param to]. The level stays in its
## own file; one that had none takes this one. Written in its own file, it is saved.
func save_copy(to: String) -> Error:
	var error: Error = LevelFile.write(_session.level, to)
	if error == OK and (path.is_empty() or to == path):
		path = to
		_session.history.mark_saved()
	return error


## The levels of the store, with the one being edited as it is now, not as it was saved:
## its card shows what the person sees in the editor.
func _listed() -> Array[LevelStore.Entry]:
	var entries: Array[LevelStore.Entry] = store.list()
	for entry: LevelStore.Entry in entries:
		if entry.path == path:
			entry.level = _session.level
	return entries


func _close_window() -> void:
	if _window != null:
		_window.close_window()


func _on_unsaved_answered(answer: StringName) -> void:
	var what: Callable = _after_answer
	_after_answer = Callable()
	if not what.is_valid():
		return
	if answer == LevelEditorLevelsWindow.CANCEL:
		if _is_open_to_ask:
			_close_window()
		return
	if answer == LevelEditorLevelsWindow.SAVE:
		var error: Error = save()
		if error != OK:
			# Nothing is left behind unsaved: the question stays, with the reason.
			_after_answer = what
			_window.ask_about_unsaved(
				_session.level.name, "Not saved: %s." % LevelStore.reason_of(error)
			)
			return
	_is_open_to_ask = false
	what.call()


func _on_window_closed() -> void:
	_after_answer = Callable()
	_is_open_to_ask = false
