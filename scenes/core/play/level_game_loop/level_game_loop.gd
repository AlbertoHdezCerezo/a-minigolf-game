class_name LevelGameLoop
extends Loop
## The game's flow while a level is played: it starts with the ball on the tee, puts it back there
## when its controller asks or when it is lost, and ends when the level is completed or failed, as
## the LevelGameMode it is played under says. Its controller's router feeds the drags of the level,
## its HUD takes presses only while the controller is on, and its pinches zoom the level's view,
## which the HUD shows. It tells a LevelGameState what the ball, the cup and the level report, and
## acts when the status changes. A ball that comes to rest ready for a shot shows its ready pulse.
## It feeds the state the time that goes by, and its HUD shows the state's shots and time, or how
## the limits of its mode stand. Started with a Level, it plays the level's hole in the biome, the
## environment and the mode the level says, and can introduce it by its name and its limits. It says
## how the level stands each time the ball lies ready for another shot, and started with that it
## goes on from there. Its HUD can pause it: a PauseLoop then has the focus, everything in the hole
## stands still, and the level goes on, starts again or is left as that ends. It keeps the replay:
## every shot that counts, in any game mode. The level ends with it in its result, and a completed
## one with its score. FLOW-01, FLOW-02, FLOW-03, FLOW-04, FLOW-05,
## FLOW-06, FLOW-07, FLOW-08, FLOW-09, HUD-01, HUD-02, HUD-03, HUD-04, SCN-08, BALL-09, LVL-06,
## LVL-08, RULE-05, RULE-06, RULE-07, RULE-08, RULE-09, SAVE-01, ARC-14, ARC-26,
## ARC-27, ARC-34, ARC-38, ARC-39, ARC-41.

## The hole's status became `status`: each change is sent once.
signal status_changed(status: LevelGameState.Status)
## The ball lies ready for the next shot, where a shot left it or back on the tee: the level now
## stands as [param progress] says, which names no course level (SAVE-01).
signal progressed(progress: LevelProgress)

## Where the level stands between its start and its end (RULE-05).
enum CompletionState {
	## Neither completed nor failed yet.
	PLAYING,
	## Every rule of its mode was satisfied.
	COMPLETED,
	## A constraint of its mode was broken first.
	FAILED,
}

## How the loop ends: the level was completed (RULE-05).
const COMPLETED: StringName = &"completed"
## How the loop ends: the level was failed (RULE-05).
const FAILED: StringName = &"failed"
## How the loop ends: the player left the level, with nothing to say of how it went (FLOW-06).
const LEFT: StringName = &"left"
## The key of the LevelResult in the data the loop ends with. It carries the replay (RULE-09).
const RESULT: StringName = &"result"
## The key of the LevelScore of a completed level in the data the loop ends with (RULE-08).
const SCORE: StringName = &"score"
## The key of the ShotRecording to show at the end of the level in the data the loop ends with: the
## best shot of a completed one, the last of a failed one. Null when none was recorded.
const SHOT: StringName = &"shot"
## The key of the translation key of what ran out in the data a failed level ends with.
const FAILED_WORDS: StringName = &"failed_words"
## The key of the Level to play in the data the loop starts with. It says its own hole and mode,
## so nothing else is read (LVL-06).
const LEVEL: StringName = &"level"
## The key of the hole to play in the data the loop starts with: a HoleData, or the path
## of a hole file. Without one the loop plays the hole in place again, or [member hole_path]
## when there is none.
const HOLE: StringName = &"hole"
## The key of the LevelGameMode to play under in the data the loop starts with. A hole given
## without one is played to hole out; started with neither, the loop keeps the mode in place
## (RULE-06).
const MODE: StringName = &"mode"
## The key of the LevelProgress to go on from in the data the loop starts with. Without one, or
## when the hole has changed since, the ball starts on the tee (SAVE-01).
const PROGRESS: StringName = &"progress"
## The key of the LevelRecord of the level in the data the loop starts with, whose best results its
## pause shows. Without one it shows none (FLOW-09).
const RECORD: StringName = &"record"

## The hole file the loop plays when it is started with none.
@export_file("*.json") var hole_path: String

## A short wait after holing out, so the cup's drop sound can play (BALL-06).
@export_range(0.0, 3.0, 0.1, "suffix:s") var hole_out_delay: float = 1.0

## What each part of a play is worth (RULE-08).
@export var score_config: ScoreConfig

## How far up the level slides while it is paused, to leave room for the sheet (FLOW-09).
@export_range(0.0, 200.0, 1.0, "suffix:px") var pause_lift: float = 78.0

## The hole it plays, also seen behind the menu (ARC-30).
var hole: Hole:
	get:
		return _hole

## How much of the HUD shows, from 0 to 1, for whoever takes it from there.
var hud_presence: float:
	get:
		return _hud.presence
## How long the introduction takes between two levels, in seconds.
var introduction_time: float:
	get:
		return _introduction.length

var _state: LevelGameState = LevelGameState.new()
## The level being played; one without a name for a hole played without a level.
var _level: Level = Level.new()
## The game's own sun and wind: what a level leaves out is taken from it (LVL-08).
var _usual_environment: LevelEnvironmentConfig
## What is kept of the level being played; null when it was never played.
var _record: LevelRecord
var _mode: LevelGameMode = LevelGameMode.new()
var _score_rules: ScoreRules
## Where the ball went in every shot that counts; null before the first (RULE-09).
var _replay: LevelReplay
var _completion_state: CompletionState = CompletionState.PLAYING
## Whether the player left the level from its last pause.
var _is_left: bool = false
## Counts the times the ball was holed, so a pause for an earlier drop can't end a later one.
var _drops: int = 0

@onready var _hole: Hole = %Hole
@onready var _controller: LevelGameController = %LevelGameController
@onready var _hud: LevelGameHud = %LevelGameHud
@onready var _introduction: LevelIntroduction = %LevelIntroduction
@onready var _shot_recorder: ShotRecorder = %ShotRecorder
@onready var _pause: PauseLoop = %PauseLoop


func _ready() -> void:
	_usual_environment = _hole.environment
	_introduction.hole = _hole
	_score_rules = ScoreRules.new(score_config)
	# First to hear of a shot's end: the level may be over with it.
	_shot_recorder.ball = _hole.ball
	_shot_recorder.shot_recorded.connect(_on_shot_recorder_shot_recorded)
	_hole.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	_hole.ball.shot_taken.connect(_introduction.close_title.unbind(1))
	_hole.ball.came_to_rest.connect(_on_ball_came_to_rest)
	_hole.build_changed.connect(_on_hole_build_changed)
	_hole.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	_state.shots_changed.connect(_hud.show_shots)
	_state.seconds_changed.connect(_hud.show_time)
	_state.shots_changed.connect(_update_limits.unbind(1))
	_state.seconds_changed.connect(_update_limits.unbind(1))
	_controller.reset_requested.connect(_start_again)
	Draggable.connect_all_in(_hole, _controller.drag_input_router)
	_controller.enabled_changed.connect(_on_controller_enabled_changed)
	_on_controller_enabled_changed(_controller.enabled)
	_controller.pinch_detector.pinched.connect(_hole.camera_rig.zoom_by)
	_controller.pinch_detector.pinch_ended.connect(_hole.camera_rig.settle_zoom)
	_hole.camera_rig.zoom_changed.connect(_hud.show_zoom)
	_hud.pause_pressed.connect(_on_hud_pause_pressed)
	_pause.presence_changed.connect(_on_pause_presence_changed)
	_pause.play_requested.connect(_on_pause_play_requested)
	_pause.ended.connect(_on_pause_ended.unbind(1))


## The time of the hole runs in physics steps, like the ball: a long frame adds no time the
## ball did not move through (FLOW-05). It waits while the player cannot play: a level left
## half-way may lie behind the menu, or be paused.
func _physics_process(delta: float) -> void:
	if _completion_state != CompletionState.PLAYING or _hole.is_held:
		return
	if _controller.enabled:
		_state.tick(delta)
	if is_running:
		_update_completion_state()


func _start(data: Dictionary) -> void:
	_pause.end(PauseLoop.RESUMED)
	_record = data.get(RECORD)
	_put_in_place(data)
	reset()
	if data.has(PROGRESS):
		var progress: LevelProgress = data[PROGRESS]
		_resume(progress)
	_hud.show_limits(_mode.constraints, _state)
	_introduction.prepare(_level.name, _mode.constraints, _state)


## The one that answers the player: the pause while there is one, or else the level (ARC-38).
func _pass_focus() -> void:
	super()
	if _pause == null:
		return
	_pause.has_focus = has_focus and _pause.is_running
	controller.enabled = has_focus and not _pause.is_running


## Puts the level under [constant LEVEL] in `data` in place. Without one it is a hole: the one
## under [constant HOLE], the one in place, or the one at [member hole_path], played under the mode
## under [constant MODE]. A hole given has the game's usual environment.
func _put_in_place(data: Dictionary) -> void:
	if data.has(LEVEL):
		var level: Level = data[LEVEL]
		_open_level(level)
		return
	if data.has(MODE):
		_mode = data[MODE]
	elif data.has(HOLE):
		_mode = LevelGameMode.new()
	if not data.has(HOLE) and _hole.build != null:
		return
	_level = Level.new()
	_hole.apply_environment(_usual_environment)
	var given: Variant = data.get(HOLE, hole_path)
	if given is HoleData:
		var hole_data: HoleData = given
		_hole.open_hole(hole_data)
	elif given is String:
		var path: String = given
		_hole.open_file(path)
	else:
		push_error("LevelGameLoop: '%s' is neither a hole nor the path of one." % given)


## Starts the hole again: the ball back on the tee, at rest (FLOW-03, FLOW-04).
func reset() -> void:
	_hole.reset()
	_start_afresh()


## Goes on with the drag of [param other]: the finger that started the level already aims
## (FLOW-08, ARC-34).
func take_over_drag(other: DragInputRouter) -> void:
	_controller.drag_input_router.take_over(other)


## Shows [param presence] of the HUD, from 0 to 1 (FLOW-08).
func show_hud(presence: float) -> void:
	_hud.show_presence(presence)


## Shows the introduction of the level [param seconds] after its hole began to arrive, with the HUD
## that comes in with it (RULE-07, FLOW-07).
func show_introduction(seconds: float) -> void:
	_introduction.show_at(seconds)
	show_hud(_introduction.hud_presence_at(seconds))


## Ends the introduction where it is: the ball is on the tee and the HUD is there.
func end_introduction() -> void:
	_introduction.stop()
	show_hud(1.0)


## Introduces the level by its name and its limits while the player already plays it, as the menu
## gives way (RULE-07, FLOW-08).
func introduce() -> void:
	_introduction.play_title()


## What is going on in the hole.
func get_status() -> LevelGameState.Status:
	return _state.status


## Puts the hole of [param level] in place as the level says it is played. It is the hole that
## ships with the game, also when the player saved a changed one under its id: a level is the
## same for everybody. Its biome is only a look, so the player's own copy of it shows. Without a
## level, or when its hole cannot be read, everything in place stays (LVL-06).
func _open_level(level: Level) -> void:
	if level == null:
		push_error("LevelGameLoop: there is no level to play.")
		return
	var holes := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))
	var parsed: Parsed = holes.read(level.hole)
	if parsed.value == null:
		push_error(
			(
				"LevelGameLoop: '%s', the hole of level '%s', cannot be read. %s"
				% [level.hole, level.id, parsed.error]
			)
		)
		return
	# Read for this level alone, so naming another biome in it changes no other level.
	var hole_data: HoleData = parsed.value
	if not level.biome.is_empty():
		hole_data.biome = level.biome
	_mode = level.mode
	_level = level
	var environment: LevelEnvironmentConfig = _usual_environment
	if level.environment != null:
		environment = level.environment.completed_with(_usual_environment)
	_hole.apply_environment(environment)
	_hole.open_hole(hole_data)


## Goes on from [param progress], unless the hole is not the one the ball lay in: its place could
## now be inside a wall. A level whose limits it breaks already, because they changed, starts from
## the tee too: it would fail before the player does anything.
func _resume(progress: LevelProgress) -> void:
	var replay: LevelReplay = progress.replay
	var is_same_hole: bool = _hole.data != null and replay != null
	if not is_same_hole or replay.hole_fingerprint != _hole_fingerprint():
		return
	_hole.ball.place_at(progress.ball_position)
	_state.resume(progress.shots, progress.seconds)
	# A copy: what is saved stays as it was said.
	_replay = replay.copy()
	if _is_game_failed():
		reset()


## Starts a level under way again from the tee, and says so when anything had been played.
func _start_again() -> void:
	var was_played: bool = _state.shots > 0
	reset()
	if was_played:
		progressed.emit(_progress())


func _progress() -> LevelProgress:
	var progress := LevelProgress.new()
	progress.shots = _state.shots
	progress.seconds = _state.elapsed
	progress.ball_position = _hole.ball.global_position
	progress.replay = _replay_to_take_along()
	return progress


## The replay so far, as it stands now: the shots to come are not added to it. One too long to be
## saved each time the ball stops leaves its best shot, so the score of a level gone on with loses
## nothing (SAVE-01).
func _replay_to_take_along() -> LevelReplay:
	if _replay == null:
		return null
	if LevelProgress.can_take(_replay):
		return _replay.copy()
	var kept := LevelReplay.new(_replay.hole_fingerprint)
	kept.shots = [_score_rules.best_of(_replay.shots)]
	return kept


## The fingerprint of the hole in place; empty when there is none.
func _hole_fingerprint() -> String:
	return _hole.data.fingerprint() if _hole.data != null else ""


## Nothing is shot or timed yet, the limits start again, and the player can shoot (RULE-04).
func _start_afresh() -> void:
	_completion_state = CompletionState.PLAYING
	_shot_recorder.clear()
	# A new one, never the old one emptied: a result that was given keeps its own.
	_replay = null
	_state.reset()
	_update_shooting()


## Ends the level once it is completed or failed. The rules go first: holing out with the last
## shot allowed completes it (RULE-05).
func _update_completion_state() -> void:
	if _is_game_completed():
		_completion_state = CompletionState.COMPLETED
		_end_after_the_drop()
	elif _is_game_failed():
		_completion_state = CompletionState.FAILED
		_update_shooting()
		_end_level()


## A holed hole is over: a pull-back must not shoot the ball out of the cup (FLOW-02). So is a
## failed level, also when its ball still rolls.
func _update_shooting() -> void:
	var is_holed: bool = _state.status == LevelGameState.Status.HOLED
	_hole.set_shooting_enabled(not is_holed and _completion_state != CompletionState.FAILED)


func _is_game_completed() -> bool:
	return _mode.is_completed_by(_state)


## Any broken constraint fails the level (RULE-04).
func _is_game_failed() -> bool:
	return not _mode.broken_constraints(_state).is_empty()


## Says how the level went, with its replay: a shot still under way is in it as far as it got. A
## failed level has no score, and shows its last shot (RULE-08, RULE-09).
func _end_level() -> void:
	_shot_recorder.cut_short()
	if _replay == null:
		_replay = LevelReplay.new(_hole_fingerprint())
	var shots: Array[ShotRecording] = _replay.shots
	if _completion_state == CompletionState.COMPLETED:
		var best_shot: ShotRecording = _score_rules.best_of(shots)
		var score: LevelScore = _score_rules.score_of(
			_level, _state.shots, _state.elapsed, best_shot
		)
		var result := LevelResult.new(_state.shots, _state.elapsed, true, score.total())
		result.replay = _replay
		end(COMPLETED, {RESULT: result, SCORE: score, SHOT: best_shot})
		return
	var last_shot: ShotRecording = null if shots.is_empty() else shots[-1]
	var failed := LevelResult.new(_state.shots, _state.elapsed, false)
	failed.replay = _replay
	var words: String = _mode.broken_constraints(_state)[0].broken_text()
	end(FAILED, {RESULT: failed, SHOT: last_shot, FAILED_WORDS: words})


## The HUD's ink reads over the sky at the top of the screen, and the title's over the sky where the
## title is.
func _show_ink() -> void:
	if _hole.biome != null and _hole.biome.sky != null:
		_hud.use_ink_for(_hole.biome.sky.top_color)
		_introduction.ink = _hud.config.ink_on(_hole.biome.sky_color_at(_introduction.title_height))


func _update_limits() -> void:
	_hud.update_limits(_state)


func _listen_to_the_cup() -> void:
	var cup: Cup = _hole.build.cup if _hole.build != null else null
	_shot_recorder.cup = cup
	if cup != null:
		cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
		cup.ball_left.connect(_state.ball_left_cup.unbind(1))


## Another hole is in place: its cup is the one to listen to, its sky the one to read over,
## and the hole starts afresh.
func _on_hole_build_changed() -> void:
	_listen_to_the_cup()
	_show_ink()
	_start_afresh()


## Every shot that counts is part of the replay, which starts with the first.
func _on_shot_recorder_shot_recorded(recording: ShotRecording) -> void:
	if _replay == null:
		_replay = LevelReplay.new(_hole_fingerprint())
	_replay.shots.append(recording)


## A ball at rest is ready, holed or still lost: only a ready one shows its cue, unless it just
## failed the level (BALL-09).
func _on_ball_came_to_rest() -> void:
	_state.ball_stopped()
	if _state.status == LevelGameState.Status.READY and not _is_game_failed():
		_hole.ball.show_ready()
		if _state.shots > 0:
			progressed.emit(_progress())


func _on_state_changed(status: LevelGameState.Status) -> void:
	status_changed.emit(status)
	_update_shooting()
	_hud.show_holed(status == LevelGameState.Status.HOLED)
	# A failed level is over: what comes next is its owner's word, also when its ball is lost.
	if status == LevelGameState.Status.LOST and _completion_state != CompletionState.FAILED:
		_start_again()


## Ends the loop once the drop has sounded. A reset in the meantime calls the end off.
func _end_after_the_drop() -> void:
	_drops += 1
	var drop: int = _drops
	await get_tree().create_timer(hole_out_delay).timeout
	var is_still_completed: bool = _completion_state == CompletionState.COMPLETED
	if is_inside_tree() and drop == _drops and is_still_completed:
		_end_level()


## A level that is over is not paused: what comes next is already on its way.
func _on_hud_pause_pressed() -> void:
	var is_over: bool = _completion_state != CompletionState.PLAYING
	if not is_running or is_over or _state.status == LevelGameState.Status.HOLED:
		return
	_introduction.close_title()
	_hole.is_held = true
	_is_left = false
	var best: Array[LevelResult] = []
	if _record != null:
		best = _record.best
	_pause.start({PauseLoop.LEVEL_NAME: _level.name, PauseLoop.BEST: best})
	_pass_focus()


func _on_pause_presence_changed(presence: float) -> void:
	# Left, the hole goes from where it is: whoever brings the menu back takes it there (FLOW-08).
	if not _is_left:
		_hole.lift_picture(0.0 if Settings.reduces_motion() else presence * pause_lift)


## The level gets the focus first, with the drag under way, so the finger never stops aiming.
func _on_pause_play_requested(drag: DragInputRouter) -> void:
	_hole.is_held = false
	_controller.enabled = true
	take_over_drag(drag)


func _on_pause_ended(outcome: StringName) -> void:
	_hole.is_held = false
	_pass_focus()
	match outcome:
		PauseLoop.RESTARTED:
			_start_again()
		PauseLoop.LEFT:
			_is_left = true
			# The clock ran since the ball came to rest, and the level is kept as it stands.
			if _hole.ball.is_at_rest and _state.shots > 0:
				progressed.emit(_progress())
			end(LEFT)


## The HUD answers the player only while this loop has the focus (ARC-17).
func _on_controller_enabled_changed(is_enabled: bool) -> void:
	if not is_enabled:
		UiPress.call_off_all_in(_hud)
		_hud.close_guide()
	_hud.mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if is_enabled else Control.MOUSE_BEHAVIOR_DISABLED
	)
