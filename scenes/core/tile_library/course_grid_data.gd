class_name CourseGridData
extends Resource
## The sizes of the grid every hole is built on: the tile, the height step, the border
## wall and the water. Every height in a hole is a whole number of steps.

## The side of one square tile.
@export_range(0.05, 1.0, 0.001, "suffix:m") var tile_size: float = 0.25
## The height of one step: a quarter of a tile. One layer of a level is one step high.
@export_range(0.01, 0.5, 0.0001, "suffix:m") var height_step: float = 0.0625
## How far a border wall reaches into its tile.
@export_range(0.005, 0.1, 0.001, "suffix:m") var wall_thickness: float = 0.034
## How far a border wall stands above the floor.
@export_range(0.005, 0.1, 0.001, "suffix:m") var wall_height: float = 0.034
## How far below the floor of its layer the water of a water tile lies: less than a step, for
## the block it lies in can be one step high.
@export_range(0.02, 0.06, 0.001, "suffix:m") var water_depth: float = 0.03
