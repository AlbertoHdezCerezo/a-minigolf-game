class_name BallBounceParticlesConfig
extends EditableConfig
## The bursts of particles on the ball's impacts, read by BallBounceParticles. BALL-07.

## Impacts slower than this make no burst.
@export_range(0.0, 5.0, 0.01, "suffix:m/s") var min_impact_speed: float = 0.3
## Impacts this fast or faster make the biggest burst.
@export_range(0.0, 10.0, 0.01, "suffix:m/s") var full_impact_speed: float = 3.0
## Colour of the particles.
@export var color: Color = Color.WHITE
## How long one particle lives.
@export_range(0.05, 3.0, 0.01, "suffix:s") var lifetime: float = 0.4
## Size of one particle.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var size: float = 0.006
