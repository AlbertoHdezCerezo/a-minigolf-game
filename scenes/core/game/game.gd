class_name Game
extends Node
## The main scene of release builds. It holds two loops that always exist, the course and the menu
## in front of it, and gives one of them the focus: the level seen behind the menu is the one that
## is played. Neither loop knows the other: each says what happened, and this decides. The game
## opens on the landing page, with the level the Journey stands at behind it. The first pull on the
## level is already a shot, and from there one level follows another; the end of the Journey leads
## back to its page, where another can be started. A level picked in Single Hole is played alone, in
## its own biome, and leads back to the list; the Journey's level is back once the list closes. Its
## GameCursor draws the game's own mouse pointer. It plays what the place in sight sounds like, for
## as long as the player can hear it. It tells the Journey how its levels go.
## MODE-02, MODE-03, MODE-04, FLOW-01, FLOW-02, FLOW-08, FRONT-01, FRONT-03, SAVE-01, SAVE-02,
## SND-02, SND-03, SND-04, ARC-17, ARC-29, ARC-30, ARC-32, ARC-35, ARC-37.

## Where the soundscapes that biomes name are.
const SOUNDSCAPES: String = "res://resources/core/soundscapes"

## What Single Hole offers until the game has levels and records of its own: this one hole in every
## biome, with made-up results.
const _SAMPLES: LevelList = preload("res://resources/core/menu/sample_levels.tres")
## The only course level of the course a sample is played in.
const _SAMPLE: StringName = &"sample"
## The level every sample is played on, until they are levels of their own.
const _SAMPLE_LEVEL: StringName = &"tower_stair"

## What the game remembers: the player's own, unless it is given another before it is ready.
var progress: Progress

var _journey: Journey
var _level_loop: LevelGameLoop
var _soundscapes := FileLibrary.new(Soundscape.store, PackedStringArray([SOUNDSCAPES]))

@onready var _course_loop: CourseLoop = %CourseLoop
@onready var _menu_loop: MenuLoop = %MenuLoop
@onready var _transition: MenuTransition = %MenuTransition
@onready var _pictures: LevelPictures = %LevelPictures
@onready var _soundscape_player: SoundscapePlayer = %SoundscapePlayer
@onready var _audibility: Audibility = %Audibility


func _ready() -> void:
	if progress == null:
		progress = Progress.new()
	_course_loop.level_progressed.connect(_on_course_loop_level_progressed)
	_course_loop.level_ended.connect(_on_course_loop_level_ended)
	_open_the_journey()
	_menu_loop.play_requested.connect(_on_menu_loop_play_requested)
	_menu_loop.journey_requested.connect(_play)
	_menu_loop.new_journey_requested.connect(_on_menu_loop_new_journey_requested)
	_menu_loop.level_requested.connect(_on_menu_loop_level_requested)
	_menu_loop.page_changed.connect(_on_menu_loop_page_changed)
	_menu_loop.level_sunk_changed.connect(_transition.sink_level)
	_audibility.changed.connect(_let_sound)
	_let_sound(_audibility.is_audible)
	_transition.hold_menu()
	_menu_loop.start()
	_pictures.hole = _level_loop.hole
	_pictures.set_process(false)
	_show_the_journey()
	_offer_samples()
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
	_course_loop.ended.connect(_on_course_loop_ended.unbind(2))
	_level_loop = _course_loop.level_loop
	_transition.level_loop = _level_loop
	_level_loop.hole.build_changed.connect(_take_in_the_place)
	_take_in_the_place()


## Puts the level the Journey stands at back in place of a sample.
func _bring_back_the_journey() -> void:
	_course_loop.start(_journey.resume())
	_show_biome(_level_loop.hole.data.biome)


## Shows on the Journey's page where the Journey stands.
func _show_the_journey() -> void:
	var level: Level = _journey.level()
	if level == null:
		push_error("Game: the Journey has no level to stand at.")
		return
	_menu_loop.show_journey(level.name, _pictures.picture_of(level), _journey.is_under_way())


## Returns a course of one level, to play a sample of Single Hole.
func _course_of_a_sample() -> Course:
	var course := Course.new()
	course.levels = [CourseLevel.new(_SAMPLE, _SAMPLE_LEVEL)]
	return course


func _warm_up() -> void:
	ShaderWarmUp.draw_all_in(self)
	RenderingServer.render_loop_enabled = true
	# The first picture waits until the game shows.
	RenderingServer.frame_post_draw.connect(_pictures.set_process.bind(true), CONNECT_ONE_SHOT)


## The pictures fill in once the game is open, one by one (FRONT-07).
func _offer_samples() -> void:
	var parsed: Parsed = LevelLibrary.new().read(_SAMPLE_LEVEL)
	if parsed.value == null:
		push_error("Game: no level to play the samples on. %s" % parsed.error)
		return
	var played: Level = parsed.value
	var pictures: Array[Texture2D] = []
	for listing: LevelListing in _SAMPLES.levels:
		var level := Level.new()
		level.hole = played.hole
		level.environment = played.environment
		level.biome = listing.biome
		pictures.append(_pictures.picture_of(level))
	_menu_loop.show_levels(_SAMPLES.levels, pictures)


## Shows the biome of [param id] around the level that has just been put in place: the picture of
## the one before still lies over it.
func _show_biome(id: StringName) -> void:
	_level_loop.show_biome(id)
	_take_in_the_place()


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
## nature is heard (SND-03). Pictures wait while a level is played (ARC-35).
func _give_focus_to(loop: Loop) -> void:
	for other: Loop in [_course_loop, _menu_loop]:
		if other != loop:
			other.has_focus = false
	loop.has_focus = true
	_soundscape_player.has_music = loop == _course_loop
	_pictures.is_paused = loop == _course_loop


## The menu gets out of the way of the level in place, which the player can play at once (FLOW-08).
func _play() -> void:
	_give_focus_to(_course_loop)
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


func _on_menu_loop_level_requested(index: int) -> void:
	_course_loop.start({CourseLoop.COURSE: _course_of_a_sample()})
	_show_biome(_SAMPLES.levels[index].biome)
	_play()


## The level behind every page but Single Hole is the one the Journey stands at (ARC-34).
func _on_menu_loop_page_changed(page: StringName) -> void:
	var is_of_single_hole: bool = page == NotebookStack.SINGLE_HOLE or page == NotebookStack.AWAY
	if not is_of_single_hole and not _journey.is_played_by(_course_loop):
		_bring_back_the_journey()


## The samples of Single Hole are made up, so nothing is kept of them.
func _on_course_loop_level_progressed(played: CourseLevel, level_progress: LevelProgress) -> void:
	if _journey.is_played_by(_course_loop):
		_journey.level_progressed(played, level_progress)


func _on_course_loop_level_ended(played: CourseLevel, result: LevelResult) -> void:
	if _journey.is_played_by(_course_loop):
		_journey.level_ended(played, result)


## Back to the page of its game mode (FLOW-08). The Journey stands at its first level again; a
## sample stays behind the list, ready to be played once more.
func _on_course_loop_ended() -> void:
	_give_focus_to(_menu_loop)
	var page: StringName = NotebookStack.SINGLE_HOLE
	if _journey.is_played_by(_course_loop):
		page = NotebookStack.JOURNEY
		_course_loop.start(_journey.resume())
		_show_the_journey()
	else:
		_course_loop.start()
	_transition.go_to_menu()
	_menu_loop.show_page(page)


## Lets the soundscape sound, or holds it where it is, to go on from there. One held from the
## start is loaded already, so the first touch, which may be a shot, does not wait for it.
func _let_sound(is_audible: bool) -> void:
	_soundscape_player.process_mode = PROCESS_MODE_INHERIT if is_audible else PROCESS_MODE_DISABLED


func _ink_the_page_for_the_sky() -> void:
	var biome: BiomeConfig = _level_loop.hole.biome
	if biome and biome.sky:
		_menu_loop.read_over(biome.sky)
