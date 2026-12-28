class_name Game
extends GameLoop
## The main scene of release builds: the game's holes, in the order they are played. Each
## hole is the level loop started with one level file. It starts straight into the first
## hole; holing out leads to the next one, and holing out the last closes the game, or
## starts the first hole again where the game cannot close itself. Its GameCursor draws the
## game's own mouse pointer. FLOW-01, FLOW-02, ARC-17.

## The level files of the game's holes, in the order they are played.
const HOLES: PackedStringArray = [
	"res://resources/core/levels/tower_stair.json",
]
const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)

## Whether the game can close itself: a browser tab and a phone app cannot (FLOW-02). Read
## once, when the game starts.
var can_close: bool = not (OS.has_feature("web") or OS.has_feature("mobile"))


func _ready() -> void:
	for index: int in HOLES.size():
		add_loop(loop_of(index), LEVEL_GAME_LOOP, {LevelGameLoop.LEVEL: HOLES[index]})
		if index > 0:
			add_transition(loop_of(index - 1), LevelGameLoop.HOLED, loop_of(index))
	if not can_close:
		add_transition(loop_of(HOLES.size() - 1), LevelGameLoop.HOLED, loop_of(0))
	# Without its arguments: quit would take the outcome as an exit code.
	finished.connect(get_tree().quit.unbind(2))
	start(loop_of(0))


## The name of the loop that plays the hole at [param index] of [constant HOLES].
static func loop_of(index: int) -> StringName:
	return StringName("hole_%d" % index)
