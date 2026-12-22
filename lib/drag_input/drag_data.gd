class_name DragData
extends RefCounted
## One drag, from press to release, in screen pixels. The DragInputRouter fills it in and
## reuses it from one drag to the next, so a Draggable copies what it wants to keep. It also
## carries who took the drag: Draggables bid for it when it is offered, and the highest
## priority keeps it. SHOT-01, SCN-04, ARC-11.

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
## The Draggable that took this drag, or null when nobody did.
var taker: Draggable


## [param draggable] wants this drag. It keeps it unless a higher priority bids too; of two
## equal priorities, the first to bid keeps it.
func bid(draggable: Draggable) -> void:
	if taker == null or draggable.priority > taker.priority:
		taker = draggable


## The taker gives the drag up: nobody holds it for the rest of the gesture.
func release() -> void:
	taker = null
