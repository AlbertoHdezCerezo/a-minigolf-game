class_name BallConfig
extends EditableConfig
## The ball's size, physics and colour, read by Ball and BallPhysics. BALL-01, BALL-02, BALL-03,
## BALL-04, BALL-10.

@export_group("Physics")
## The ball's radius: a real minigolf ball.
@export_range(0.005, 0.1, 0.001, "suffix:m") var radius: float = 0.021
## Gravity's pull.
@export_range(0.0, 30.0, 0.01, "suffix:m/s²") var gravity: float = 9.81
## Share of gravity's pull down a slope for a rolling ball: 5/7 for a solid sphere.
@export_range(0.0, 1.0, 0.001) var rolling_inertia_factor: float = 0.714
## How much rolling slows the ball, as a share of gravity's pull into the ground. Never pushes
## the ball back.
@export_range(0.0, 2.0, 0.005) var rolling_resistance: float = 0.08
## Share of the speed into a wall that the ball keeps after bouncing off it.
@export_range(0.0, 1.0, 0.01) var wall_restitution: float = 0.7
## Share of the speed along a wall that a bounce takes away.
@export_range(0.0, 1.0, 0.01) var wall_friction: float = 0.1
## Share of the downward speed the ball keeps when it bounces on landing.
@export_range(0.0, 1.0, 0.01) var ground_restitution: float = 0.4
## Below this downward speed a landing starts rolling instead of bouncing.
@export_range(0.0, 3.0, 0.01, "suffix:m/s") var landing_bounce_speed: float = 0.3
## Steepest surface that counts as ground; anything steeper is a wall.
@export_range(0.0, 89.0, 0.5, "suffix:°") var max_ground_angle_degrees: float = 40.0
## How far below the ball ground is still followed before the ball flies.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var ground_snap_distance: float = 0.005
## A ball on the ground that moves slower than this, on average over rest_time, counts as still.
@export_range(0.0, 0.5, 0.001, "suffix:m/s") var rest_speed: float = 0.01
## How long the ball stays still before it is at rest.
@export_range(0.0, 2.0, 0.01, "suffix:s") var rest_time: float = 0.3

@export_group("Look")
## The ball's colour: its own, not the biome's (ART-01).
@export var color: Color = Color.WHITE
