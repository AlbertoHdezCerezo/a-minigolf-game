class_name LevelEditorPlayTest
extends SubViewportContainer
## A level being played inside the editor, in the phone frame: the real level loop, with its
## shot, ball and camera, in a viewport and a world of its own, so nothing of the editor's
## view is in it. It ends when the hole is holed or when the editor stops it.

## The play-test is over: the hole was holed, or it was stopped.
signal finished

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
const PLAY: StringName = &"play"

var _viewport: SubViewport
var _game: GameLoop


func _init() -> void:
	stretch = true
	visible = false


## Plays [param level] in [param phone], a rectangle of the screen.
func start(level: LevelData, phone: Rect2) -> void:
	stop()
	place(phone)
	visible = true
	_viewport = SubViewport.new()
	_viewport.name = &"Phone"
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = true
	add_child(_viewport)
	_game = GameLoop.new()
	_game.name = &"Game"
	_viewport.add_child(_game)
	_game.add_loop(PLAY, LEVEL_GAME_LOOP)
	_game.finished.connect(_on_game_finished)
	_game.start(PLAY, {LevelGameLoop.LEVEL: level})


## Puts the game in [param phone], a rectangle of the screen: the window changed size.
func place(phone: Rect2) -> void:
	position = phone.position
	size = phone.size


## Stops the play-test, if one is running.
func stop() -> void:
	if _viewport == null:
		return
	remove_child(_viewport)
	_viewport.queue_free()
	_viewport = null
	_game = null
	visible = false
	finished.emit()


func is_playing() -> bool:
	return _viewport != null


## The loop being played, or null.
func get_loop() -> LevelGameLoop:
	return _game.get_active() as LevelGameLoop if _game != null else null


func _on_game_finished() -> void:
	# The loop that just ended is still running its last call: it is put away after it.
	stop.call_deferred()
