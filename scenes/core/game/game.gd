class_name Game
extends GameLoop
## The main scene of release builds: the game's loops and how one leads to the next. It
## starts straight into the hole, and when the ball is holed it closes the game, or starts
## the hole again where the game cannot close itself. FLOW-01, FLOW-02, ARC-17.

## The loop that plays the hole.
const LEVEL: StringName = &"level"
const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)

## Whether the game can close itself: a browser tab and a phone app cannot (FLOW-02). Read
## once, when the game starts.
var can_close: bool = not (OS.has_feature("web") or OS.has_feature("mobile"))


func _ready() -> void:
	add_loop(LEVEL, LEVEL_GAME_LOOP)
	if not can_close:
		add_transition(LEVEL, LevelGameLoop.HOLED, LEVEL)
	finished.connect(get_tree().quit)
	start(LEVEL)
