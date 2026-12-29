class_name Game
extends Node
## The main scene of release builds. It holds two loops that always exist, the level and the menu
## in front of it, and gives one of them the focus: the level seen behind the menu is the one
## that is played. Neither loop knows the other: each says what happened, and this decides. The
## game opens on the landing page. The first pull on the level is already its first shot, and
## holing out leads back to the landing page. Its GameCursor draws the game's own mouse pointer.
## FLOW-01, FLOW-02, FLOW-08, ARC-17, ARC-30.

## The level file behind the menu.
const LEVEL: String = "res://resources/core/levels/tower_stair.json"

@onready var _level_loop: LevelGameLoop = %LevelGameLoop
@onready var _menu_loop: MenuLoop = %MenuLoop
@onready var _transition: MenuTransition = %MenuTransition


func _ready() -> void:
	_level_loop.ended.connect(_on_level_loop_ended.unbind(2))
	_level_loop.level.course_changed.connect(_on_level_course_changed)
	_menu_loop.play_requested.connect(_on_menu_loop_play_requested)
	_menu_loop.level_sunk_changed.connect(_transition.sink_level)
	_level_loop.start({LevelGameLoop.LEVEL: LEVEL})
	_transition.hold_menu()
	_menu_loop.start()
	_give_focus_to(_menu_loop)


## Only one loop answers the player (ARC-17).
func _give_focus_to(loop: Loop) -> void:
	for other: Loop in [_level_loop, _menu_loop]:
		if other != loop:
			other.has_focus = false
	loop.has_focus = true


## The level gets the focus first, with the drag under way, so the finger never stops aiming
## (ARC-34).
func _on_menu_loop_play_requested(drag: DragInputRouter) -> void:
	_level_loop.has_focus = true
	_level_loop.take_over_drag(drag)
	_give_focus_to(_level_loop)
	_transition.go_to_level()
	_menu_loop.show_page(NotebookStack.AWAY)


## The hole stays in place and is ready to play again (FLOW-02).
func _on_level_loop_ended() -> void:
	_give_focus_to(_menu_loop)
	_level_loop.start()
	_transition.go_to_menu()
	_menu_loop.show_page(NotebookStack.LANDING)


func _on_level_course_changed() -> void:
	var biome: BiomeConfig = _level_loop.level.biome
	if biome and biome.sky:
		_menu_loop.read_over(biome.sky)
