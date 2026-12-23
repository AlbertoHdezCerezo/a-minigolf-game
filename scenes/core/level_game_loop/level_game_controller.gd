class_name LevelGameController
extends LoopController
## The input of a level being played. It asks for a reset on R or a two-finger tap, its
## DragInputRouter feeds the drags of the level, the shot and the turn of the view, and its
## PinchDetector the zoom of the view. FLOW-03, SHOT-01, SCN-04, SCN-08, ARC-14.

## The player asked to start the hole again (FLOW-03).
signal reset_requested

## The input action that resets the hole.
const RESET_ACTION: StringName = &"reset"
## How many fingers tap to reset the hole on a touch screen.
const RESET_FINGERS: int = 2

## Reads the drags of the level: its Draggables connect to it.
@onready var drag_input_router: DragInputRouter = %DragInputRouter
## Reads the pinches of the level: they zoom its view.
@onready var pinch_detector: PinchDetector = %PinchDetector
@onready var _tap_detector: TapDetector = %TapDetector


func _ready() -> void:
	_tap_detector.tapped.connect(_on_tap_detector_tapped)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RESET_ACTION):
		reset_requested.emit()
		get_viewport().set_input_as_handled()


func _on_tap_detector_tapped(finger_count: int) -> void:
	if finger_count == RESET_FINGERS:
		reset_requested.emit()
