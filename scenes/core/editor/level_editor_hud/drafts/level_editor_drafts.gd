class_name LevelEditorDrafts
extends RefCounted
## What a panel of the level editor does with a kind of file that is changed in it: each is
## read from a library, and a change starts a draft of it, kept in a status, until it is
## saved or given up. New ones and copies are drafts too, with no file until they are first
## saved. What it keeps is a Resource that says where it differs from another of its kind,
## with a [code]differs_at[/code]. EDIT-13, ARC-22.

## What it keeps, or what is said of it, is another: a draft, the picked one, a file read
## again or a problem.
signal changed

## What a copy is called, after the original in the gap.
const COPY_NAME: StringName = &"editor.details.copy_name"
## What is said of one that could not be saved or deleted, with the reason in the gap.
const NOT_SAVED: StringName = &"editor.details.not_kept"
const NOT_DELETED: StringName = &"editor.details.not_deleted"

## Where the files are kept. Given another, [method refresh] reads it.
var library: FileLibrary
## Which one is picked, and the drafts.
var status: LevelEditorDraftsStatus:
	set(value):
		if status != null:
			status.changed.disconnect(_on_status_changed)
		status = value
		if status != null:
			status.changed.connect(_on_status_changed)

## Each as it is in its file, by id.
var _kept: Dictionary[StringName, Resource] = {}
## Why the last save or delete failed, and of which one.
var _problem: String = ""
var _problem_id: StringName = &""


## Reads the files of the library again: after one was saved or deleted elsewhere.
func refresh() -> void:
	_kept.clear()
	for id: StringName in library.ids():
		var parsed: Parsed = library.read(id)
		if parsed.value == null:
			push_warning("%s is left out: %s" % [library.path_of(id), parsed.error])
			continue
		_kept[id] = parsed.value
	changed.emit()


## Returns the ids of all it has: the ones with a file, then the ones being made.
func ids() -> Array[StringName]:
	var all: Array[StringName] = _kept.keys()
	for id: StringName in status.drafts:
		if id not in _kept:
			all.append(id)
	return all


## Returns the one called [param id] as it is in its file, or null when it has none.
func kept(id: StringName) -> Resource:
	return _kept.get(id)


## Returns the one called [param id] as it shows, with its changes not saved, or null when
## there is none.
func shown(id: StringName) -> Resource:
	if status == null:
		return kept(id)
	return status.drafts.get(id, kept(id))


## Whether the one called [param id] has changes not saved.
func is_changed(id: StringName) -> bool:
	return id in status.drafts


## How many settings of the one called [param id] are not as in its file: none, for one with
## no file.
func count_changes(id: StringName) -> int:
	return _count_differences(shown(id), kept(id)) if kept(id) != null else 0


## Whether the one called [param id] can be deleted: it is saved on this device, or was
## never saved and is only its changes. One that comes with the game stays.
func can_delete(id: StringName) -> bool:
	return library.is_saved(id) or kept(id) == null


## Returns why the one called [param id] could not be saved or deleted, when it was the last
## asked for, or an empty text.
func problem_of(id: StringName) -> String:
	return _problem if id == _problem_id else ""


## Starts [param draft] as one of its own, called by its name, and picks it.
func start(draft: Resource) -> void:
	var making: Array[StringName] = status.drafts.keys()
	var id: StringName = library.free_id(draft.resource_name, making)
	status.set_draft(id, draft)
	status.picked_id = id


## Starts a copy of the one called [param id] as it shows, with its changes not saved. The
## copy of one with no name is called [param untitled].
func copy(id: StringName, untitled: String) -> void:
	var draft: Resource = library.copy_of(shown(id), tr(COPY_NAME), untitled)
	start(draft)


## Changes the one called [param id] with [param edit], a function that is given its draft.
## One changed back to what is in its file has no changes left.
func change(id: StringName, edit: Callable) -> void:
	if shown(id) == null:
		return
	var draft: Resource = status.drafts.get(id)
	if draft == null:
		draft = Duplicator.duplicate_of(kept(id))
	edit.call(draft)
	var is_as_kept: bool = (
		kept(id) != null
		and kept(id).resource_name == draft.resource_name
		and _count_differences(draft, kept(id)) == 0
	)
	if is_as_kept:
		status.drop_draft(id)
	else:
		status.set_draft(id, draft)


## Gives the one called [param id] the name [param name].
func rename(id: StringName, name: String) -> void:
	change(id, func(draft: Resource) -> void: draft.resource_name = name)


## Saves the changes of the one called [param id].
func save(id: StringName) -> void:
	var draft: Resource = status.drafts[id]
	if _is_done(id, library.save(id, draft), NOT_SAVED):
		_kept[id] = draft
		status.drop_draft(id)


## Gives up the changes of the one called [param id]. One never saved is gone with them.
func discard(id: StringName) -> void:
	_problem = ""
	if kept(id) == null:
		_leave(id)
	status.drop_draft(id)


## Deletes the one called [param id], with its changes. One of the game's that was saved over
## is again as it comes with the game.
func delete(id: StringName) -> void:
	# One never saved is only its changes.
	var error: Error = library.delete(id) if library.is_saved(id) else OK
	if _is_done(id, error, NOT_DELETED):
		_leave(id)
		status.drop_draft(id)
		refresh()


func _count_differences(one: Resource, other: Resource) -> int:
	var settings: Array[StringName] = one.call(&"differs_at", other)
	return settings.size()


## Whether [param error] is none. Any other is told as the problem of the one called
## [param id], in the words of [param failure].
func _is_done(id: StringName, error: Error, failure: StringName) -> bool:
	_problem_id = id
	_problem = "" if error == OK else tr(failure).format({reason = error_string(error)})
	if error != OK:
		changed.emit()
	return error == OK


## A method, and not the signal itself, so the connection goes when this does.
func _on_status_changed() -> void:
	changed.emit()


func _leave(id: StringName) -> void:
	if status.picked_id == id:
		status.picked_id = &""
