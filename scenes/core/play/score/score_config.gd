class_name ScoreConfig
extends EditableConfig
## What each part of a play is worth, read by ScoreRules. RULE-08, DBG-01, CODE-04.

@export_group("Shots")
## A level played in as many shots as its par.
@export_range(0, 5000, 50, "suffix:points") var at_par: int = 1000
## More for each shot under par, and less for each over it.
@export_range(0, 2000, 50, "suffix:points") var under_par: int = 500
@export_range(0, 2000, 50, "suffix:points") var over_par: int = 300
## No completed level scores less than this.
@export_range(0, 1000, 10, "suffix:points") var least: int = 100

@export_group("Time")
## For each second the clock shows under the target time, and at most.
@export_range(0, 200, 5, "suffix:points") var second_under_target: int = 20
@export_range(0, 2000, 50, "suffix:points") var time_most: int = 500

@export_group("Bumps")
## The first wall of a shot. Each new wall is worth this much more than the one before.
@export_range(0, 500, 5, "suffix:points") var new_wall: int = 50
## The most walls that count.
@export_range(0, 20) var new_walls_most: int = 5
## A wall that was hit before in the same shot, and how many of those count.
@export_range(0, 500, 5, "suffix:points") var same_wall: int = 25
@export_range(0, 20) var same_walls_most: int = 4
## Two hits are on one straight wall when it faces the same way, give or take this much, and they
## are no further than this from one line.
@export_range(0.0, 45.0, 0.5, "suffix:°") var same_wall_angle: float = 5.0
@export_range(0.0, 0.5, 0.005, "suffix:m") var same_wall_distance: float = 0.03

@export_group("Air")
## For each tenth of a second in the air.
@export_range(0, 200, 5, "suffix:points") var tenth_in_the_air: int = 25
