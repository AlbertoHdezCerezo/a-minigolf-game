class_name CourseProgress
extends RefCounted
## How one run of a course goes: the progress of each course level played, in order, which is the
## way taken. The last one is where the player is, and once it is over the run is too. Its
## [member store] saves it. SAVE-01, ARC-32.

## Where the progress of courses is kept on the disk.
static var store := CourseProgressStore.new()

## The levels played, in order.
var levels: Array[LevelProgress] = []


## Returns the level the player is at, or null when no run is in progress.
func current() -> LevelProgress:
	if levels.is_empty() or levels.back().state != LevelProgress.State.PLAYING:
		return null
	return levels.back()


## The ball came to lie ready for a shot at [param played], which now stands as
## [param level_progress] says.
func level_progressed(played: CourseLevel, level_progress: LevelProgress) -> void:
	_go_to(played)
	level_progress.course_level = played.id
	levels[-1] = level_progress


## [param played] ended with [param result]: the run goes on to the level [param course] says
## follows, or is over when none does.
func level_ended(course: Course, played: CourseLevel, result: LevelResult) -> void:
	_go_to(played)
	var next: CourseLevel = course.next_after(played, result)
	if next == played:
		levels[-1] = LevelProgress.new(played.id)
		return
	var ended := LevelProgress.new(played.id)
	ended.state = (
		LevelProgress.State.COMPLETED if result.is_completed else LevelProgress.State.FAILED
	)
	ended.shots = result.shots
	ended.seconds = result.seconds
	levels[-1] = ended
	if next != null:
		levels.append(LevelProgress.new(next.id))


## [param played], which was over, was played again: the run goes back to it, and on from there as
## [param way_on] says, also when that is the result it already went on from.
func level_replayed(course: Course, played: CourseLevel, way_on: LevelResult) -> void:
	while not levels.is_empty() and levels.back().course_level != played.id:
		levels.pop_back()
	if not levels.is_empty():
		levels[-1] = LevelProgress.new(played.id)
	level_ended(course, played, way_on)


## A level other than the one the player is at starts a new run there.
func _go_to(played: CourseLevel) -> void:
	var reached: LevelProgress = current()
	if reached == null or reached.course_level != played.id:
		levels = [LevelProgress.new(played.id)]
