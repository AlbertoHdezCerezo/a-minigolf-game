class_name LevelLayoutData
extends Resource
## Where the reusable pieces of a level are placed, in world coordinates (metres). The course
## baker reads it; a tile builder will read it later. LVL-01, ART-02, ARC-05.

## The centre of the tee, on the floor of the tee deck.
@export var tee_position: Vector3
## The centre of the cup, on the floor of the green.
@export var cup_position: Vector3
