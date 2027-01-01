class_name ResultLoop
extends Loop
## The end of a level: the notebook of its game mode comes up half-way, the hole makes room for it,
## and the best shot is played again over the hole, each dot with what it is worth and a note of the
## harp. Then the shot lifts off and becomes a straight line on the page, with a small flag at its
## end, and the score lands over it. A failed level shows its last shot and what ran out. Stickers
## lead on, back to the tee or away, and work at once; a tap anywhere else shows how it ends.
## Nothing goes on by itself. It knows nothing of the course, nor of the level but what it is
## started with. Out of sight, it draws nothing. RULE-08, FRONT-05, ARC-17, ARC-40.
##
## [codeblock]
## result_loop.start({ResultLoop.SCORE: score, ResultLoop.SHOT: shot, ResultLoop.HAS_NEXT: true})
## [/codeblock]

## [param presence] of the notebook shows now, from 0 to 1, for the hole to make room.
signal presence_changed(presence: float)

## How the loop ends: the player goes on to the next level.
const NEXT: StringName = &"next"
## How the loop ends: the player plays the level again.
const RETRY: StringName = &"retry"
## How the loop ends: the player leaves the level. The page is blank then, for the notebook of the
## menu to take its place.
const LEFT: StringName = &"left"
## How the loop ends when whoever holds it goes on without the player.
const CLOSED: StringName = &"closed"
## The key of the LevelScore in the data the loop starts with. Without one the level was failed.
const SCORE: StringName = &"score"
## The key of the ShotRecording to show, in the data the loop starts with. It may be null.
const SHOT: StringName = &"shot"
## The key of whether the score is a new best, in the data the loop starts with.
const IS_NEW_BEST: StringName = &"is_new_best"
## The key of whether there is a next level, in the data the loop starts with.
const HAS_NEXT: StringName = &"has_next"
## The key of the translation key of what ran out, in the data the loop starts with. Only a failed
## level says it.
const FAILED_WORDS: StringName = &"failed_words"

const _NOTEBOOK: PackedScene = preload("res://scenes/core/play/result_loop/result_notebook.tscn")
## The most a frame counts for, in seconds: a long one does not skip a part of it.
const _LONGEST_STEP: float = 0.05
## When the line turns from the ink of the hole to that of the page, after it lifts off.
const _INK_AFTER: float = 0.3
const _INK_TIME: float = 0.45
## How long the line takes to get thinner once it is on the page.
const _THIN_TIME: float = 0.3

@export var config: ResultConfig
## The game mode whose notebook it is.
@export var notebook: NotebookData:
	set(value):
		if value == notebook:
			return
		notebook = value
		if is_node_ready():
			_put_notebook()

var _timeline: ResultTimeline
var _tune: ResultTune
## Since the end began to show.
var _seconds: float = 0.0
## Where each point of the shot shows now.
var _shown := PackedVector2Array()
var _presence := ParameterSequence.new(0.0)
## How much of it all shows, with reduced motion.
var _opacity := ParameterSequence.new(0.0)
## How much of what is on the page shows: it fades before the page turns.
var _ink := ParameterSequence.new(1.0)
## How much of the shot shows: it fades when the player goes on before it is on the page.
var _shot_shown := ParameterSequence.new(1.0)
var _sequences: Array[ParameterSequence] = [_presence, _opacity, _ink, _shot_shown]
## Whether the player leaves, and the page is on its way to be blank.
var _is_leaving: bool = false

@onready var _controller: PaperController = %PaperController
@onready var _level_pull: LevelPull = %LevelPull
@onready var _stage: PaperStage = %PaperStage
@onready var _layer: CanvasLayer = %PaperLayer
@onready var _picture: PaperPicture = %PaperPicture
@onready var _trace: ShotTrace = %ShotTrace
@onready var _callouts: ShotCallouts = %ShotCallouts
@onready var _page: ResultNotebook = %ResultNotebook


func _ready() -> void:
	Draggable.connect_all_in(self, _controller.drag_input_router)
	_level_pull.tapped.connect(_skip)
	if notebook != null and notebook != _page.data:
		_put_notebook()
	else:
		_listen_to_the_notebook()
	_set_shown(false)


func _process(delta: float) -> void:
	var step: float = minf(delta, _LONGEST_STEP)
	if is_running:
		_seconds += step
	for sequence: ParameterSequence in _sequences:
		sequence.step(step)
	_page.step(step)
	if is_running:
		_page.set_stickers_enabled(not _is_leaving and _seconds >= config.stickers_after)
		_play_due(step)
	_show()
	# The notebook of the menu takes its place where it waits, so it comes up first.
	if _is_leaving and is_running and not _ink.is_moving() and not _page.is_moving():
		end(LEFT)
	elif not is_running and not _is_on_its_way():
		_set_shown(false)


func _start(data: Dictionary) -> void:
	var score: LevelScore = data.get(SCORE)
	var is_new_best: bool = data.get(IS_NEW_BEST, false)
	var failed_words: String = data.get(FAILED_WORDS, "")
	var has_next: bool = data.get(HAS_NEXT, false)
	var shot: ShotRecording = data.get(SHOT)
	_timeline = ResultTimeline.new(shot, score, config)
	_tune = ResultTune.new(_timeline, is_new_best)
	_seconds = 0.0
	_is_leaving = false
	_ink.animate_value(1.0)
	_shot_shown.animate_value(1.0)
	_shown.resize(_timeline.points.size())
	_trace.timeline = _timeline
	_callouts.open(_timeline)
	_page.open(_timeline, is_new_best, failed_words, has_next)
	_page.come_up()
	if Settings.reduces_motion():
		_presence.animate_value(1.0)
		_go(_opacity, 1.0, Vector2(0.0, config.fade_time))
		_skip()
	else:
		_opacity.animate_value(1.0)
		_go(_presence, 1.0, config.make_room)
	_set_shown(true)
	_page.step(0.0)
	_show()


## The notebook goes down as the hole comes back, or gives way at once to the one of the menu.
func _end() -> void:
	_page.hover(Vector2.INF)
	_page.hush()
	_page.go_down()
	_callouts.clear()
	if _seconds < _timeline.rest:
		_go(_shot_shown, 0.0, Vector2(0.0, config.fade_time))
	if Settings.reduces_motion():
		_go(_opacity, 0.0, Vector2(0.0, config.fade_time))
		return
	_go(_presence, 0.0, config.give_back)
	if _is_leaving:
		_page.hide_below()


func _go(sequence: ParameterSequence, to: float, plan: Vector2) -> void:
	sequence.cancel_waiting()
	sequence.animate_value(to, plan.y, plan.x)


func _is_on_its_way() -> bool:
	return _presence.is_moving() or _opacity.is_moving() or _page.is_moving()


## Puts the notebook of [member notebook] in place of the one there.
func _put_notebook() -> void:
	_page.queue_free()
	_stage.remove_child(_page)
	_page = _NOTEBOOK.instantiate()
	_page.data = notebook
	_stage.add_child(_page)
	Draggable.connect_all_in(_page, _controller.drag_input_router)
	_listen_to_the_notebook()


func _listen_to_the_notebook() -> void:
	_controller.hovered.connect(_page.hover)
	_page.page_tapped.connect(_skip)
	_page.next_pressed.connect(end.bind(NEXT))
	_page.retry_pressed.connect(end.bind(RETRY))
	_page.leave_pressed.connect(_leave)


## The page is blank before the loop ends.
func _leave() -> void:
	_is_leaving = true
	_page.set_stickers_enabled(false)
	_go(_ink, 0.0, Vector2(0.0, config.fade_ink))


## Shows at once how it ends, which can still be heard.
func _skip() -> void:
	if not is_running or _seconds >= _timeline.rest:
		return
	_seconds = _timeline.rest + maxf(config.new_best_after, config.ring_time) + config.words_time
	_page.hush()
	_tune.skip_to_end()


func _play_due(delta: float) -> void:
	_tune.advance(delta)
	var cue: ResultCue = _tune.take_due()
	while cue != null:
		_page.sound(cue)
		cue = _tune.take_due()


func _set_shown(is_shown: bool) -> void:
	set_process(is_shown)
	_layer.visible = is_shown
	_stage.process_mode = PROCESS_MODE_INHERIT if is_shown else PROCESS_MODE_DISABLED
	_stage.is_away = not is_shown
	if not is_shown:
		_trace.clear()
		_page.hide_below()
		_presence.animate_value(0.0)
		_opacity.animate_value(0.0)
		presence_changed.emit(0.0)


func _show() -> void:
	# With reduced motion it is all there at once, and what shows of it is how far it has faded in.
	presence_changed.emit(_presence.value * _opacity.value)
	_page.set_ink(_ink.value)
	_page.show_at(_seconds)
	# The picture is premultiplied, so all of it fades and not only its opacity.
	_picture.modulate = Color.WHITE * _opacity.value
	for index: int in _shown.size():
		_shown[index] = _point_at(_timeline.shares[index], _timeline.points[index])
	_show_trace()
	_callouts.show_at(_seconds, _place_of)


func _show_trace() -> void:
	var landed: float = smoothstep(0.0, _INK_TIME, _seconds - _timeline.lift - _INK_AFTER)
	_trace.ink = config.hole_ink.lerp(config.page_ink, landed)
	var thinner: float = clampf((_seconds - _timeline.rest) / _THIN_TIME, 0.0, 1.0)
	_trace.width_share = lerpf(1.0, config.page_line_share, thinner)
	_trace.modulate.a = _ink.value * _opacity.value * _shot_shown.value
	_trace.show_at(_seconds, _shown)


## Returns where the point [param share] along the shot shows, which was at [param place] in the
## hole.
func _point_at(share: float, place: Vector3) -> Vector2:
	var straight: float = _timeline.straight_at(_seconds, share)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if straight >= 1.0 or camera == null:
		return _page.line_at(share)
	var on_the_hole: Vector2 = camera.unproject_position(place)
	return on_the_hole.lerp(_page.line_at(share), straight)


## Returns where the dot [param share] along the shot shows.
func _place_of(share: float) -> Vector2:
	return _shown[_timeline.shares.bsearch(share)]
