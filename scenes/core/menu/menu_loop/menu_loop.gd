class_name MenuLoop
extends Loop
## Everything in front of the level: the title and the hint of the landing page, and the notebooks
## of the game modes. How the page opens and how it leaves are animations of the scene, and it
## comes back as it left. Which page is open is a state inside it. It never touches the level: it
## says when to play it, and how deep in the fog it still lies while the page opens. Out of sight,
## it draws nothing, has no level pictures in memory and costs nothing.
## FLOW-01, FRONT-01, FRONT-02, FRONT-03, FRONT-04, ARC-31, ARC-35.

## The player wants to play the level behind the menu. The drag of [param drag], if there is one
## under way, is already a shot.
signal play_requested(drag: DragInputRouter)
## The player wants to start the journey, or to go on with it (FRONT-03).
signal journey_requested
## The player wants a new journey in place of the one under way, and has confirmed it (MODE-02).
signal new_journey_requested
## The player picked the level [param level] in Single Hole, to play it (MODE-03).
signal level_requested(level: StringName)
## Single Hole is now about the level [param level]: it can be made ready behind (ARC-34).
signal level_focused(level: StringName)
## The menu goes to [param page].
signal page_changed(page: StringName)
## The level lies [param metres] down in the fog.
signal level_sunk_changed(metres: float)

const _OPEN: StringName = &"open"
const _LEAVE: StringName = &"leave"
## How it leaves with reduced motion.
const _FADE: StringName = &"fade"

## What says which ink reads over the sky.
@export var ui_theme: UiThemeConfig
## How many times faster the page opens once a finger hurries it.
@export_range(1.0, 20.0, 0.5) var hurry: float = 5.0
## How much slower than it left the page comes back.
@export_range(0.1, 1.0, 0.01) var return_pace: float = 0.69
## Where on the way out the page comes back from after a level, in seconds: the rest is its wait for
## a notebook to close.
@export_range(0.0, 2.0, 0.01, "suffix:s") var return_from_level: float = 0.76

## How many metres the level is down in the fog. The opening moves it.
@export_range(0.0, 5.0, 0.05, "suffix:m") var level_sunk: float = 0.0:
	set(value):
		if value != level_sunk:
			level_sunk = value
			level_sunk_changed.emit(value)

## Whether nothing moves by itself. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced():
	set(value):
		is_motion_reduced = value
		if is_node_ready():
			_pass_on_motion()

## The page the menu is on: the present one, but for the moment it changes.
var _page: StringName = NotebookStack.LANDING

@onready var _controller: PaperController = %PaperController
@onready var _level_pull: LevelPull = %LevelPull
@onready var _text_layer: CanvasLayer = %TextLayer
@onready var _title: LandingTitle = %LandingTitle
@onready var _swipe_hint: SwipeHint = %SwipeHint
@onready var _stage: PaperStage = %PaperStage
@onready var _stack: NotebookStack = %NotebookStack
@onready var _journey_page: JourneyPage = _stack.get_page(NotebookStack.JOURNEY)
@onready var _single_hole_page: SingleHolePage = _stack.get_page(NotebookStack.SINGLE_HOLE)
@onready var _paper_layer: CanvasLayer = %PaperLayer
@onready var _opening: AnimationPlayer = %Opening
@onready var _leaving: AnimationPlayer = %Leaving


func _ready() -> void:
	Draggable.connect_all_in(self, _controller.drag_input_router)
	_controller.drag_input_router.drag_offered.connect(_hurry.unbind(1))
	_controller.hovered.connect(_stack.hover)
	_level_pull.pulled.connect(_on_level_pull_pulled)
	_level_pull.tapped.connect(_on_level_pull_tapped)
	_stack.page_changed.connect(_on_stack_page_changed)
	_journey_page.play_pressed.connect(journey_requested.emit)
	_journey_page.journey_reset_confirmed.connect(new_journey_requested.emit)
	_single_hole_page.play_requested.connect(level_requested.emit)
	_single_hole_page.level_focused.connect(level_focused.emit)
	_pass_on_motion()
	set_process(false)


func _process(_delta: float) -> void:
	if _page != NotebookStack.AWAY:
		return
	if not (_stack.is_moving() or _opening.is_playing() or _leaving.is_playing()):
		_set_shown(false)


## Goes to [param page], one of the pages of a NotebookStack: the landing page, the page of a game
## mode, or away, to leave the level alone on the screen. [param is_from_result] says that the
## notebook at the end of a level is on the screen, for the page to be under its own.
func show_page(page: StringName, is_from_result: bool = false) -> void:
	_set_shown(true)
	_stack.show_page(page, is_from_result)


## Gives its pages the game modes they are about, and the library of level pictures.
func set_up(
	journey: Journey, single_hole: SingleHole, level_picture_library: LevelPictureLibrary
) -> void:
	_single_hole_page.set_up(single_hole, level_picture_library)
	_journey_page.set_up(journey, level_picture_library)


## Writes the title and the hint in the ink that reads over [param sky], which lies behind them.
func read_over(sky: SkyConfig) -> void:
	var ink: Color = ui_theme.scheme_for(sky.center_color).ink
	_title.ink = ink
	_swipe_hint.modulate = Color(ink, _swipe_hint.modulate.a)


## Opens the landing page.
func _start(_data: Dictionary) -> void:
	_set_shown(true)
	_stack.put_on(NotebookStack.LANDING)
	_page = NotebookStack.LANDING
	_stack.wait_below()
	# There at once, if it had left.
	_leaving.play(_LEAVE)
	_leaving.stop()
	_opening.speed_scale = 1.0
	_stack.come_in_pace = 1.0
	_opening.play(_OPEN)
	_opening.advance(_opening.current_animation_length if is_motion_reduced else 0.0)


## The player need not wait for the page to open.
func _hurry() -> void:
	_opening.speed_scale = hurry
	_stack.come_in_pace = hurry


## Leaves, from wherever its way back has got.
func _leave() -> void:
	_leaving.play(_FADE if is_motion_reduced else _LEAVE)


## Comes back the way it left, from wherever that has got.
func _come_back(is_from_level: bool) -> void:
	if is_motion_reduced:
		_leaving.play_backwards(_FADE)
		return
	# Once it is over, the player no longer knows where it ended.
	var has_left: bool = not _leaving.is_playing()
	_leaving.play(_LEAVE, -1.0, -return_pace, has_left)
	if is_from_level and _leaving.current_animation_position > return_from_level:
		_leaving.seek(return_from_level)


func _pass_on_motion() -> void:
	_swipe_hint.is_motion_reduced = is_motion_reduced
	_stack.is_motion_reduced = is_motion_reduced


## Shows the menu and lets it move, or takes it off the screen.
func _set_shown(is_shown: bool) -> void:
	set_process(is_shown)
	_text_layer.visible = is_shown
	_paper_layer.visible = is_shown
	var mode: ProcessMode = PROCESS_MODE_INHERIT if is_shown else PROCESS_MODE_DISABLED
	_text_layer.process_mode = mode
	_stage.process_mode = mode
	_stage.is_away = not is_shown
	if is_shown:
		_journey_page.load_level_picture()
		_single_hole_page.load_level_pictures()
	else:
		_journey_page.unload_level_picture()
		_single_hole_page.unload_level_pictures()


func _on_stack_page_changed(page: StringName) -> void:
	_hurry()
	if page == NotebookStack.LANDING:
		_come_back(_page == NotebookStack.AWAY)
	elif _page == NotebookStack.LANDING:
		_leave()
	_page = page
	page_changed.emit(page)


## Pulled back on the landing page, the finger already aims (FRONT-01).
func _on_level_pull_pulled() -> void:
	if _page == NotebookStack.LANDING:
		play_requested.emit(_controller.drag_input_router)


## The level outside an open notebook leads back to the landing page (FRONT-02).
func _on_level_pull_tapped() -> void:
	if _page != NotebookStack.LANDING:
		show_page(NotebookStack.LANDING)
