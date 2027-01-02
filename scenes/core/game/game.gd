class_name Game
extends Node
## The main scene of release builds. It holds two loops that always exist, the course and the menu
## in front of it, and gives one of them the focus: the level seen behind the menu is the one that
## is played. Neither loop knows the other: each says what happened, and this decides. The game
## opens on the landing page, with the level the Journey stands at behind it. The first pull on the
## level is already a shot, with the name and the limits of the level coming in, and from there one
## level follows another; the end of the Journey leads back to its page, where another can be
## started. A level picked in Single Hole is made ready behind the list, is played alone and leads
## back to the list; the Journey's level is back once the list closes. Its GameCursor draws the
## game's own mouse pointer. It plays what the place in sight sounds like, for as long as the player
## can hear it. It tells the game mode being played how its levels go.
## RULE-07, MODE-02, MODE-03, MODE-04, FLOW-01, FLOW-02, FLOW-08, FRONT-01, FRONT-03, SAVE-01,
## SAVE-02, SND-02, SND-03, SND-04, ARC-17, ARC-29, ARC-30, ARC-32, ARC-35, ARC-37.

## Where the soundscapes that biomes name are.
const SOUNDSCAPES: String = "res://resources/core/soundscapes"

## What the game remembers: the player's own, unless it is given another before it is ready.
var progress: Progress

var _journey: Journey
var _single_hole: SingleHole
var _level_loop: LevelGameLoop
var _level_picture_library := LevelPictureLibrary.new()
var _soundscapes := FileLibrary.new(Soundscape.store, PackedStringArray([SOUNDSCAPES]))

@onready var _course_loop: CourseLoop = %CourseLoop
@onready var _menu_loop: MenuLoop = %MenuLoop
@onready var _transition: MenuTransition = %MenuTransition
@onready var _level_picture_drawer: LevelPictureDrawer = %LevelPictureDrawer
@onready var _soundscape_player: SoundscapePlayer = %SoundscapePlayer
@onready var _audibility: Audibility = %Audibility


func _ready() -> void:
	if progress == null:
		progress = Progress.new()
	_course_loop.records = progress
	_course_loop.level_progressed.connect(_on_course_loop_level_progressed)
	_course_loop.level_ended.connect(_on_course_loop_level_ended)
	_course_loop.level_replayed.connect(_on_course_loop_level_replayed)
	_open_the_journey()
	_menu_loop.play_requested.connect(_on_menu_loop_play_requested)
	_menu_loop.journey_requested.connect(_play)
	_menu_loop.new_journey_requested.connect(_on_menu_loop_new_journey_requested)
	_menu_loop.level_requested.connect(_on_menu_loop_level_requested)
	_menu_loop.level_focused.connect(_put_in_place)
	_menu_loop.page_changed.connect(_on_menu_loop_page_changed)
	_menu_loop.level_sunk_changed.connect(_transition.sink_level)
	_audibility.changed.connect(_let_sound)
	_let_sound(_audibility.is_audible)
	_transition.hold_menu()
	_menu_loop.start()
	_level_picture_drawer.library = _level_picture_library
	_level_picture_drawer.hole = _level_loop.hole
	_level_picture_drawer.set_process(false)
	_single_hole = SingleHole.new(progress, _journey.level_ids())
	_menu_loop.set_up(_journey, _single_hole, _level_picture_library)
	_give_focus_to(_menu_loop)
	# Nothing shows until everything is ready. What is drawn has to be in the world first, which it
	# is one frame later.
	RenderingServer.render_loop_enabled = false
	get_tree().process_frame.connect(_warm_up, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	RenderingServer.render_loop_enabled = true


## Puts the level the Journey stands at behind the menu, and listens to the loop that plays it.
func _open_the_journey() -> void:
	_journey = Journey.new(progress)
	_course_loop.start(_journey.resume())
	# Only now: a course that cannot start would be started again and again. The Journey that
	# ships always can, which the tests check.
	_course_loop.ended.connect(_on_course_loop_ended)
	_level_loop = _course_loop.level_loop
	_transition.level_loop = _level_loop
	_level_loop.hole.build_changed.connect(_take_in_the_place)
	_take_in_the_place()


## Returns the game mode of the level in place.
func _mode_in_place() -> GameMode:
	return _journey if _journey.is_played_by(_course_loop) else _single_hole


## Puts the level [param id] of Single Hole in place, unless it already is (ARC-34).
func _put_in_place(id: StringName) -> void:
	if not _single_hole.is_in_place(id, _course_loop):
		_course_loop.start(_single_hole.start(id))


func _warm_up() -> void:
	ShaderWarmUp.draw_all_in(self)
	RenderingServer.render_loop_enabled = true
	# The first level picture waits until the game shows.
	RenderingServer.frame_post_draw.connect(
		_level_picture_drawer.set_process.bind(true), CONNECT_ONE_SHOT
	)


## The page is written, and the place sounds, as the biome around the level asks.
func _take_in_the_place() -> void:
	_ink_the_page_for_the_sky()
	_play_soundscape()


## Plays the soundscape of the biome around the level. The player fades into it, or goes on when
## it is the same (SND-03).
func _play_soundscape() -> void:
	var biome: BiomeConfig = _level_loop.hole.biome
	if biome == null or biome.soundscape.is_empty():
		_soundscape_player.play(null)
		return
	var parsed: Parsed = _soundscapes.read(biome.soundscape)
	if parsed.value == null:
		push_error("Game: no soundscape '%s'. %s" % [biome.soundscape, parsed.error])
	var soundscape: Soundscape = parsed.value
	_soundscape_player.play(soundscape)


## Only one loop answers the player (ARC-17). The music belongs to the level: behind the menu only
## nature is heard (SND-03). Level pictures wait while a level is played (ARC-35).
func _give_focus_to(loop: Loop) -> void:
	for other: Loop in [_course_loop, _menu_loop]:
		if other != loop:
			other.has_focus = false
	loop.has_focus = true
	_soundscape_player.has_music = loop == _course_loop
	_level_picture_drawer.is_paused = loop == _course_loop


## The menu gets out of the way of the level in place, which the player can play at once, and which
## says its name and its limits meanwhile (RULE-07, FLOW-08).
func _play() -> void:
	_give_focus_to(_course_loop)
	_level_loop.introduce()
	_transition.go_to_level()
	_menu_loop.show_page(NotebookStack.AWAY)


## The level gets the focus first, with the drag under way, so the finger never stops aiming
## (ARC-34).
func _on_menu_loop_play_requested(drag: DragInputRouter) -> void:
	_course_loop.has_focus = true
	_level_loop.take_over_drag(drag)
	_play()


func _on_menu_loop_new_journey_requested() -> void:
	_course_loop.start(_journey.start())
	_play()


## Picked quickly, the level may not be behind the page yet.
func _on_menu_loop_level_requested(level: StringName) -> void:
	_put_in_place(level)
	_play()


## The level behind every page but Single Hole is the one the Journey stands at (ARC-34).
func _on_menu_loop_page_changed(page: StringName) -> void:
	var is_of_single_hole: bool = page == NotebookStack.SINGLE_HOLE or page == NotebookStack.AWAY
	if not is_of_single_hole and not _journey.is_played_by(_course_loop):
		_course_loop.start(_journey.resume())


func _on_course_loop_level_progressed(played: CourseLevel, level_progress: LevelProgress) -> void:
	_mode_in_place().level_progressed(played, level_progress)


func _on_course_loop_level_ended(played: CourseLevel, result: LevelResult) -> void:
	_mode_in_place().level_ended(played, result)


func _on_course_loop_level_replayed(
	played: CourseLevel, result: LevelResult, way_on: LevelResult
) -> void:
	_mode_in_place().level_replayed(played, result, way_on)


## Back to the page of its game mode (FLOW-06, FLOW-08). The Journey stands at its first level
## again, or as it was left; a level of Single Hole stays behind the list, ready to be played once
## more.
func _on_course_loop_ended(_outcome: StringName, data: Dictionary) -> void:
	_give_focus_to(_menu_loop)
	var page: StringName = NotebookStack.SINGLE_HOLE
	if _journey.is_played_by(_course_loop):
		page = NotebookStack.JOURNEY
		_course_loop.start(_journey.resume())
	else:
		_course_loop.start()
	_transition.go_to_menu()
	var is_from_result: bool = data.get(CourseLoop.IS_FROM_RESULT, false)
	_menu_loop.show_page(page, is_from_result)


## Lets the soundscape sound, or holds it where it is, to go on from there. One held from the
## start is loaded already, so the first touch, which may be a shot, does not wait for it.
func _let_sound(is_audible: bool) -> void:
	_soundscape_player.process_mode = PROCESS_MODE_INHERIT if is_audible else PROCESS_MODE_DISABLED


func _ink_the_page_for_the_sky() -> void:
	var biome: BiomeConfig = _level_loop.hole.biome
	if biome and biome.sky:
		_menu_loop.read_over(biome.sky)
