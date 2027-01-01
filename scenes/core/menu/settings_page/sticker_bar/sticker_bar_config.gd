class_name StickerBarConfig
extends EditableConfig
## How the stickers of a StickerBar come down on their places and peel off them, and how a finger
## moves along it. Lengths are design pixels, angles degrees, times seconds. FRONT-09, CODE-04.

@export_group("Sticking")
## Where a sticker comes from and goes to, from its place.
@export var held_off: Vector2 = Vector2(4.0, 14.0)
## How far it is turned there, on top of its own turn, and how much larger it is.
@export_range(-45.0, 45.0, 0.5) var held_turn: float = -14.0
@export_range(1.0, 2.0, 0.01) var held_scale: float = 1.14
@export_range(0.01, 1.0, 0.01) var stick_time: float = 0.22
@export_range(0.01, 1.0, 0.01) var peel_time: float = 0.18
## How long after the one before the next one moves, when several do.
@export_range(0.0, 0.5, 0.01) var step_time: float = 0.045

@export_group("Finger")
## Further than this along the bar, a tap becomes a slide.
@export_range(0.0, 40.0, 1.0) var tap_reach: float = 8.0
