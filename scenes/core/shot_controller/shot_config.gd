class_name ShotConfig
extends EditableConfig
## How a pull-back becomes a shot, read by ShotController and ShotHud. Distances are on the
## ball's horizontal plane. SHOT-01, SHOT-02, SHOT-08.

## A release closer to the ball than this cancels the shot.
@export_range(0.0, 1.0, 0.005, "suffix:m") var cancel_distance: float = 0.08
## A pull this long or longer gives full power.
@export_range(0.01, 2.0, 0.01, "suffix:m") var max_power_distance: float = 0.3
## Shape of the power curve: 1 is linear, above 1 gives finer control of soft shots.
@export_range(0.25, 4.0, 0.05) var power_exponent: float = 1.0
## The ball's speed at full power.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var max_speed: float = 3.0
## Time from the release to the shot: what the HUD's dot takes to dive into the ball. 0 shoots
## on the release.
@export_range(0.0, 0.5, 0.01, "suffix:s") var dive_time: float = 0.12
