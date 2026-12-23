class_name InputConfig
extends EditableConfig
## How touches and clicks are read: double presses, taps, the size of a touch and drag speeds,
## read by DragInputRouter, TapDetector, PinchDetector and Draggable3D. Distances are shares of
## the screen width. SCN-04, SCN-08, SHOT-01, FLOW-03.

## Longest time between two presses of a double press.
@export_range(0.05, 1.0, 0.01, "suffix:s") var double_press_time: float = 0.3
## Farthest apart two presses of a double press can be.
@export_range(0.0, 0.5, 0.005) var double_press_distance: float = 0.08
## Size of a touch, about a fingertip: anything this close to a target grabs it.
@export_range(0.0, 0.5, 0.005) var min_touch_size: float = 0.12
## Time over which a drag's speed is measured on release.
@export_range(0.01, 0.5, 0.01, "suffix:s") var velocity_window: float = 0.08
## Longest time from the first finger down to the last finger up, for a tap with several
## fingers.
@export_range(0.05, 1.0, 0.01, "suffix:s") var tap_time: float = 0.25
## Farthest any finger can move during a tap with several fingers.
@export_range(0.0, 0.5, 0.005) var tap_distance: float = 0.03
## How much one notch of the mouse wheel zooms the view.
@export_range(1.0, 2.0, 0.01) var wheel_zoom_step: float = 1.1
## Wheel notches closer in time than this count for less, so a burst of them zooms no
## faster than a wheel turned by hand.
@export_range(0.0, 0.5, 0.005, "suffix:s") var wheel_notch_time: float = 0.05
