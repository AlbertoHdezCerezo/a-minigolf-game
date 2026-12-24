class_name Game
extends GameLoop
## The main scene of release builds: the game's loops and how one leads to the next. It
## starts straight into the first hole, built from tiles; holing out leads to the Tower
## Stair, and holing out there closes the game, or starts the first hole again where the game
## cannot close itself. On a desktop a key opens the level editor, and leaving the editor
## starts the first hole again. FLOW-01, FLOW-02, ARC-17.

## The loop that plays the first hole, built from tiles.
const TILE_HOLE: StringName = &"tile_hole"
## The loop that plays the Tower Stair, the hole of Prototype I.
const TOWER_STAIR: StringName = &"tower_stair"
## The loop of the level editor, and the outcome it ends with when the person leaves it.
const EDITOR: StringName = &"editor"
const EDITOR_CLOSED: StringName = &"closed"
## The input action that opens the level editor.
const OPEN_EDITOR_ACTION: StringName = &"open_editor"
const TILE_HOLE_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/tile_hole_game_loop.tscn"
)
const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
## The scene of the level editor. It is loaded only where the editor can open, and this
## script names none of the editor's classes: a phone and a browser load nothing of it.
const LEVEL_EDITOR_LOOP: String = "res://scenes/core/level_editor/level_editor_loop.tscn"

## Whether the level editor can be opened: it is a tool for the mouse and the keyboard of a
## desktop. Read once, when the game starts.
var can_edit: bool = OS.has_feature("pc")
## Whether the game can close itself: a browser tab and a phone app cannot (FLOW-02). Read
## once, when the game starts.
var can_close: bool = not (OS.has_feature("web") or OS.has_feature("mobile"))


func _ready() -> void:
	Cursors.apply()
	add_loop(TILE_HOLE, TILE_HOLE_GAME_LOOP)
	add_loop(TOWER_STAIR, LEVEL_GAME_LOOP)
	add_transition(TILE_HOLE, LevelGameLoop.HOLED, TOWER_STAIR)
	if not can_close:
		add_transition(TOWER_STAIR, LevelGameLoop.HOLED, TILE_HOLE)
	if can_edit:
		add_loop(EDITOR, load(LEVEL_EDITOR_LOOP) as PackedScene)
		add_transition(EDITOR, EDITOR_CLOSED, TILE_HOLE)
	finished.connect(get_tree().quit)
	start(TILE_HOLE)


func _unhandled_input(event: InputEvent) -> void:
	if not can_edit or not event.is_action_pressed(OPEN_EDITOR_ACTION):
		return
	if get_active_name() != EDITOR:
		start(EDITOR)
		get_viewport().set_input_as_handled()
