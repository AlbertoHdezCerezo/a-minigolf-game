class_name PenPart
extends Resource
## One length of a pen: a cone or a cylinder with flat faces. FRONT-06.

## Where it starts along the pen (x) and its radius there (y), in design pixels.
@export var from: Vector2
## Where it ends and its radius there.
@export var to: Vector2
@export var color: Color = Color.WHITE
## The colour of every other face. Clear: the same as the rest.
@export var other_color: Color = Color.TRANSPARENT
## The colour of the ink that shows inside every other face. Clear: none.
@export var ink_color: Color = Color.TRANSPARENT
## How many faces it has round it.
@export_range(3, 16) var sides: int = 6
