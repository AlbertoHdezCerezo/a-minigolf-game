class_name Game
extends Node
## The main scene of release builds. It holds two loops that always exist, the level and the menu
## in front of it, and gives one of them the focus: the level seen behind the menu is the one that
## is played. Neither loop knows the other: each says what happened, and this decides. The game
## opens on the landing page. The first pull on the level is already its first shot, and completing
## it leads back to the landing page; a failed level starts again. A level picked in Single Hole is
## played in its own biome, and leads back to the list. Its GameCursor draws the game's own mouse
## pointer. It plays what the place in sight sounds like, for as long as the player can hear it.
## MODE-03, FLOW-01, FLOW-02, FLOW-08, SND-02, SND-03, SND-04, ARC-17, ARC-30, ARC-35, ARC-37.

## The hole file behind the menu.
const HOLE: String = "res://resources/core/holes/tower_stair.json"
## Where the soundscapes that biomes name are.
const SOUNDSCAPES: String = "res://resources/core/soundscapes"

## What Single Hole offers until the game has levels and records of its own: this one hole in every
## biome, with made-up results.
const _SAMPLES: LevelList = preload("res://resources/core/menu/sample_levels.tres")

## The page the level being played leads back to.
var _page_after: StringName = NotebookStack.LANDING
## The biome around the level, by its id.
var _biome: StringName
var _soundscapes := FileLibrary.new(Soundscape.store, PackedStringArray([SOUNDSCAPES]))

@onready var _level_loop: LevelGameLoop = %LevelGameLoop
@onready var _menu_loop: MenuLoop = %MenuLoop
@onready var _transition: MenuTransition = %MenuTransition
@onready var _pictures: LevelPictures = %LevelPictures
@onready var _soundscape_player: SoundscapePlayer = %SoundscapePlayer
@onready var _audibility: Audibility = %Audibility


func _ready() -> void:
	_level_loop.ended.connect(_on_level_loop_ended)
	_level_loop.hole.build_changed.connect(_on_hole_build_changed)
	_menu_loop.play_requested.connect(_on_menu_loop_play_requested)
	_menu_loop.level_requested.connect(_on_menu_loop_level_requested)
	_menu_loop.page_changed.connect(_on_menu_loop_page_changed)
	_menu_loop.level_sunk_changed.connect(_transition.sink_level)
	_audibility.changed.connect(_let_sound)
	_let_sound(_audibility.is_audible)
	_level_loop.start({LevelGameLoop.HOLE: HOLE})
	_transition.hold_menu()
	_menu_loop.start()
	_give_focus_to(_menu_loop)
	# Nothing shows until everything is ready. What is drawn has to be in the world first, which it
	# is one frame later.
	RenderingServer.render_loop_enabled = false
	get_tree().process_frame.connect(_take_pictures, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	RenderingServer.render_loop_enabled = true


func _warm_up() -> void:
	ShaderWarmUp.draw_all_in(self)
	RenderingServer.render_loop_enabled = true


func _take_pictures() -> void:
	var biomes: Array[StringName] = []
	for listing: LevelListing in _SAMPLES.levels:
		biomes.append(listing.biome)
	var pictures: Array[Texture2D] = _pictures.take(_level_loop.hole, biomes)
	# Taking them brought the level to its place.
	_transition.hold_menu()
	_menu_loop.show_levels(_SAMPLES.levels, pictures)
	# What the pictures lie on is new in the world, so it can be drawn one frame later.
	get_tree().process_frame.connect(_warm_up, CONNECT_ONE_SHOT)


func _show_biome(id: StringName) -> void:
	if id == _biome:
		return
	_biome = id
	_transition.change_biome(id)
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
## nature is heard (SND-03).
func _give_focus_to(loop: Loop) -> void:
	for other: Loop in [_level_loop, _menu_loop]:
		if other != loop:
			other.has_focus = false
	loop.has_focus = true
	_soundscape_player.has_music = loop == _level_loop


## The level gets the focus first, with the drag under way, so the finger never stops aiming
## (ARC-34).
func _on_menu_loop_play_requested(drag: DragInputRouter) -> void:
	_page_after = NotebookStack.LANDING
	_level_loop.has_focus = true
	_level_loop.take_over_drag(drag)
	_give_focus_to(_level_loop)
	_transition.go_to_level()
	_menu_loop.show_page(NotebookStack.AWAY)


func _on_menu_loop_level_requested(index: int) -> void:
	_page_after = NotebookStack.SINGLE_HOLE
	_show_biome(_SAMPLES.levels[index].biome)
	_give_focus_to(_level_loop)
	_transition.go_to_level()
	_menu_loop.show_page(NotebookStack.AWAY)


## The level behind every page but Single Hole is the one of the landing page (ARC-34).
func _on_menu_loop_page_changed(page: StringName) -> void:
	if page != NotebookStack.SINGLE_HOLE and page != NotebookStack.AWAY:
		_show_biome(_level_loop.hole.data.biome)


## The hole stays in place and is ready to play again (FLOW-02). A failed level keeps the focus:
## the player goes straight on with the next try.
func _on_level_loop_ended(outcome: StringName, _data: Dictionary) -> void:
	if outcome == LevelGameLoop.FAILED:
		_level_loop.start()
		return
	_give_focus_to(_menu_loop)
	_level_loop.start()
	_transition.go_to_menu()
	_menu_loop.show_page(_page_after)


func _on_hole_build_changed() -> void:
	_biome = _level_loop.hole.data.biome
	_ink_the_page_for_the_sky()
	_play_soundscape()


## Lets the soundscape sound, or holds it where it is, to go on from there. One held from the
## start is loaded already, so the first touch, which may be a shot, does not wait for it.
func _let_sound(is_audible: bool) -> void:
	_soundscape_player.process_mode = PROCESS_MODE_INHERIT if is_audible else PROCESS_MODE_DISABLED


func _ink_the_page_for_the_sky() -> void:
	var biome: BiomeConfig = _level_loop.hole.biome
	if biome and biome.sky:
		_menu_loop.read_over(biome.sky)
