class_name ShotHudLayout
extends RefCounted
## Where every part of the shot HUD goes for one aim: plain numbers on the ball's horizontal
## plane, in metres from the ball's centre, x along the world's X and y along its Z. The
## ShotHud fills one in and its parts read it. SHOT-04, SHOT-05, SHOT-06, SHOT-08, SHOT-09,
## ARC-13.

## Past the cancel distance: a release would shoot.
var is_armed: bool = false
## The radius of the cancel circle.
var cancel_radius: float = 0.0
## From the ball to where the dot is drawn: at the pointer, and no further from the ball than
## the max-power distance, however far the pointer goes.
var pointer: Vector2 = Vector2.ZERO
## Unit vector from the ball to the pointer. Points right while the pointer is on the ball.
var pull_direction: Vector2 = Vector2.RIGHT
## Unit vector the ball will go: opposite the pull.
var shot_direction: Vector2 = Vector2.LEFT
## Where the dashed line starts: on the circle, on the pointer's side.
var line_start: Vector2 = Vector2.ZERO
## From the circle to the pointer: 0 while the pointer is inside the circle.
var line_length: float = 0.0
## Where the arrow starts: on the inner edge of the power arc, on the shot's side.
var arrow_start: Vector2 = Vector2.ZERO
## From the arrow's start to its tip. The tip mirrors the pointer: as far from the ball, on
## the other side, and no further than the max-power distance.
var arrow_length: float = 0.0
## The arrow's length at full power.
var arrow_max_length: float = 0.0
## How far the power arc runs clockwise from the arrow's base, in radians: a full turn at
## full power.
var arc_sweep: float = 0.0
## From the ball to where the finger went down: the centre of the start gauge.
var anchor: Vector2 = Vector2.ZERO
## Whether the start gauge shows: the drag started far enough from the ball.
var is_anchor_shown: bool = false
## The radius of the start gauge's outer ring: the pull that gives full power.
var max_power_radius: float = 0.0
## The pull is at the max-power distance or past it.
var is_full_power: bool = false


## Returns the turn about the vertical axis that points a part's local X along
## [param direction].
static func yaw_of(direction: Vector2) -> float:
	return atan2(-direction.y, direction.x)


## Works out the layout for [param aim].
func update(aim: AimData, shot_config: ShotConfig, config: ShotHudConfig) -> void:
	is_armed = aim.is_armed
	cancel_radius = shot_config.cancel_distance
	pointer = Vector2(aim.pull.x, aim.pull.z)
	var pull_distance: float = pointer.length()
	pull_direction = pointer / pull_distance if pull_distance > 0.0 else Vector2.RIGHT
	# Pulling further adds no power, so the dot stops where full power is reached.
	max_power_radius = maxf(shot_config.max_power_distance, cancel_radius)
	pull_distance = minf(pull_distance, max_power_radius)
	pointer = pull_direction * pull_distance
	shot_direction = -pull_direction
	line_start = pull_direction * cancel_radius
	line_length = maxf(pull_distance - cancel_radius, 0.0)
	var arrow_start_distance: float = maxf(cancel_radius - config.arc_width * 0.5, 0.0)
	arrow_start = shot_direction * arrow_start_distance
	arrow_max_length = maxf(shot_config.max_power_distance - arrow_start_distance, 0.0)
	arrow_length = clampf(pull_distance - arrow_start_distance, 0.0, arrow_max_length)
	arc_sweep = aim.power * TAU
	var to_anchor: Vector3 = aim.anchor_position - aim.ball_position
	anchor = Vector2(to_anchor.x, to_anchor.z)
	is_anchor_shown = anchor.length() >= config.gauge_hide_distance
	is_full_power = is_armed and aim.power >= 1.0


## Puts the pointer `share` of the way from [param released_at] to the ball, 0 to 1, and
## shortens the line with it: the dot's dive on a release (SHOT-08).
func dive_to(released_at: Vector2, share: float) -> void:
	pointer = released_at * (1.0 - clampf(share, 0.0, 1.0))
	line_length = maxf(pointer.length() - cancel_radius, 0.0)
