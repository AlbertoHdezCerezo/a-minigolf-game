class_name InputConfig
extends EditableConfig
## How touches and clicks are read: double presses, the size of a touch and drag speeds, read
## by InputRouter and Draggable3D. Distances are shares of the screen width. SCN-04, SHOT-01.

## Longest time between two presses of a double press.
@export_range(0.05, 1.0, 0.01, "suffix:s") var double_press_time: float = 0.3
## Farthest apart two presses of a double press can be.
@export_range(0.0, 0.5, 0.005) var double_press_distance: float = 0.08
## Size of a touch, about a fingertip: anything this close to a target grabs it.
@export_range(0.0, 0.5, 0.005) var min_touch_size: float = 0.12
## Time over which a drag's speed is measured on release.
@export_range(0.01, 0.5, 0.01, "suffix:s") var velocity_window: float = 0.08
