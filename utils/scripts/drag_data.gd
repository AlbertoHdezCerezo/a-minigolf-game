class_name DragData
extends RefCounted
## One drag, from press to release, in screen pixels. The InputRouter fills it in and reuses
## it from one drag to the next, so a Draggable copies what it wants to keep. SHOT-01, SCN-04,
## ARC-11.

## The gesture that started it: 1 for a press, 2 for a double press.
var press_count: int = 1
## Where the finger went down.
var start_position: Vector2
## Where the finger is now.
var position: Vector2
## Movement since the last update.
var delta: Vector2
## Pixels per second over the last moments, so a flick keeps its speed on release.
var velocity: Vector2
## Seconds since the press.
var duration: float
