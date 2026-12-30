class_name BallConfig
extends EditableConfig
## The ball's size, physics and colour, read by Ball, which applies them to its body. BALL-01,
## BALL-02, BALL-03, BALL-04, BALL-10.

@export_group("Physics")
## The ball's radius: a real minigolf ball.
@export_range(0.005, 0.1, 0.001, "suffix:m") var radius: float = 0.021
## The ball's mass: a real minigolf ball.
@export_range(0.01, 0.2, 0.001, "suffix:kg") var mass: float = 0.045
## Grip of the ball on what it touches: keeps it rolling instead of sliding.
@export_range(0.0, 1.0, 0.01) var friction: float = 0.5
## Gravity's pull.
@export_range(0.0, 30.0, 0.01, "suffix:m/s²") var gravity: float = 9.81
## How much rolling slows the ball, as a share of gravity's pull into the ground. Never pushes
## the ball back.
@export_range(0.0, 2.0, 0.005) var rolling_resistance: float = 0.06
## Below this speed, on level ground, rolling slows the ball less and less, so it glides to a
## stop instead of halting. 0 stops it at a steady rate to the end.
@export_range(0.0, 1.0, 0.01, "suffix:m/s") var glide_speed: float = 0.15
## The least the rolling resistance falls to while the ball glides, as a share of its full
## strength: enough to bring the ball to a stop.
@export_range(0.05, 1.0, 0.01) var glide_resistance_share: float = 0.25
## The ball's own bounce: how lively it lands. A wall adds its own on top.
@export_range(0.0, 1.0, 0.01) var bounce: float = 0.4
## The softest hit that counts as an impact: below it, no wall hit or landing is signalled.
@export_range(0.0, 3.0, 0.01, "suffix:m/s") var min_impact_speed: float = 0.3
## Steepest surface that counts as ground; anything steeper is a wall.
@export_range(0.0, 89.0, 0.5, "suffix:°") var max_ground_angle_degrees: float = 40.0
## A ball that moves slower than this, on average over rest_time, counts as still.
@export_range(0.0, 0.5, 0.001, "suffix:m/s") var rest_speed: float = 0.01
## How long the ball stays still before it is at rest.
@export_range(0.0, 2.0, 0.01, "suffix:s") var rest_time: float = 0.3

@export_group("Look")
## The ball's colour: its own, not the biome's (ART-01).
@export var color: Color = Color.WHITE
