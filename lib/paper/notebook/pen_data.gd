class_name PenData
extends Resource
## A pen or a pencil that lies in the wire of a notebook. FRONT-06.

## How far from the middle of the wire it lies, in design pixels.
@export var place: float = 0.0
## What it is made of, from its end to its point.
@export var parts: Array[PenPart] = []
