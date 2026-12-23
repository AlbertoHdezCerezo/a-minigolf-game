class_name Game
extends GameLoop
## The main scene of release builds: the game's loops and how one leads to the next. It
## starts straight into the first hole, built from tiles; holing out leads to the Tower
## Stair, and holing out there closes the game, or starts the first hole again where the game
## cannot close itself. FLOW-01, FLOW-02, ARC-17.

## The loop that plays the first hole, built from tiles.
const TILE_HOLE: StringName = &"tile_hole"
## The loop that plays the Tower Stair, the hole of Prototype I.
const TOWER_STAIR: StringName = &"tower_stair"
const TILE_HOLE_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/tile_hole_game_loop.tscn"
)
const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)

## Whether the game can close itself: a browser tab and a phone app cannot (FLOW-02). Read
## once, when the game starts.
var can_close: bool = not (OS.has_feature("web") or OS.has_feature("mobile"))


func _ready() -> void:
	add_loop(TILE_HOLE, TILE_HOLE_GAME_LOOP)
	add_loop(TOWER_STAIR, LEVEL_GAME_LOOP)
	add_transition(TILE_HOLE, LevelGameLoop.HOLED, TOWER_STAIR)
	if not can_close:
		add_transition(TOWER_STAIR, LevelGameLoop.HOLED, TILE_HOLE)
	finished.connect(get_tree().quit)
	start(TILE_HOLE)
