class_name SingleHole
extends GameMode
## The game mode of one level, picked by the player: it lists every level there is, says how the
## player stands with each, and has the one picked played as a course of its own. It keeps the
## results, and no run to go on with. MODE-01, MODE-03, MODE-04, SAVE-02, ARC-30.
##
## [codeblock]
## var single_hole := SingleHole.new(progress, journey.level_ids())
## course_loop.start(single_hole.start(&"tower_stair"))
## [/codeblock]

## The notebook its levels end on.
const _NOTEBOOK: NotebookData = preload("res://resources/core/notebooks/single_hole.tres")

var _progress: Progress
## Every level that can be read, in the order they are listed.
var _levels: Array[Level] = []


## The levels of [param library], as [param progress] remembers them: the ones of
## [param first_ids] first and in that order, then the rest by name.
func _init(
	progress: Progress, first_ids: Array[StringName] = [], library := LevelLibrary.new()
) -> void:
	_progress = progress
	var rest: Array[Level] = []
	var read: Dictionary[StringName, Level] = {}
	for id: StringName in library.ids():
		var parsed: Parsed = library.read(id)
		if parsed.value == null:
			push_warning("SingleHole: '%s' is left out. %s" % [id, parsed.error])
			continue
		read[id] = parsed.value
		if id not in first_ids:
			rest.append(read[id])
	for id: StringName in first_ids:
		if read.has(id):
			_levels.append(read[id])
	rest.sort_custom(
		func(a: Level, b: Level) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0
	)
	_levels.append_array(rest)


## Returns every level, with how the player stands with it now.
func listings() -> Array[LevelListing]:
	var listed: Array[LevelListing] = []
	for level: Level in _levels:
		listed.append(LevelListing.new(level, _progress.of_level(level.id)))
	return listed


## Returns what a CourseLoop starts with to play the level [param id], alone and from its tee.
func start(id: StringName) -> Dictionary:
	_course = Course.of_one(id)
	return {CourseLoop.COURSE: _course, CourseLoop.NOTEBOOK: _NOTEBOOK}


## Whether [param course_loop] has the level [param id] in place, picked here.
func is_in_place(id: StringName, course_loop: CourseLoop) -> bool:
	return is_played_by(course_loop) and _course.first().level == id


## Keeps the result of [param played].
func level_ended(played: CourseLevel, result: LevelResult) -> void:
	_progress.level_ended(played.level, result)
