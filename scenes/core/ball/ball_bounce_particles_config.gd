class_name BallBounceParticlesConfig
extends EditableConfig
## The burst of sparks on the ball's wall hits, read by BallBounceParticles. A few white water
## drops pop out of the hit, fly out a short way, and fade as they keep drifting out. They lie
## flat to the screen and fan out up, down, left or right: whichever is nearest the way the
## wall faces on screen. A harder hit, up to full_impact_speed, throws more drops, further and
## more stretched. BALL-07.

@export_group("Impact")
## Hits slower than this make no burst.
@export_range(0.0, 5.0, 0.01, "suffix:m/s") var min_impact_speed: float = 0.8
## Hits this fast or faster make the biggest burst.
@export_range(0.0, 10.0, 0.01, "suffix:m/s") var full_impact_speed: float = 3.0

## How far the drops of the softest burst fly, as a share of the biggest burst's. They take
## the same time, so they are slower too.
@export_range(0.1, 1.0, 0.05) var soft_distance_share: float = 0.6
## How big the drops of the softest burst are, as a share of the biggest burst's.
@export_range(0.1, 1.0, 0.05) var soft_size_share: float = 0.8

@export_group("Burst")
## Shards in the softest burst.
@export_range(1, 8) var amount_soft: int = 3
## Shards in the biggest burst.
@export_range(1, 8) var amount_hard: int = 4
## How wide the fan of shards opens.
@export_range(0.0, 180.0, 1.0, "suffix:°") var spread_degrees: float = 90.0
## How far from the hit a shard appears, before it flies.
@export_range(0.0, 0.1, 0.0005, "suffix:m") var start_distance: float = 0.0084
## How far a shard flies in the biggest burst.
@export_range(0.0, 0.2, 0.0005, "suffix:m") var distance: float = 0.021
## How much the distances differ: 0 all the same, 1 from half to one and a half times.
@export_range(0.0, 1.6, 0.05) var distance_randomness: float = 1.0
## How far a shard's way can turn by the end of its flight, to either side.
@export_range(0.0, 45.0, 1.0, "suffix:°") var curve_degrees: float = 8.0
## How fast a shard keeps drifting out once its flight slows down, while it holds and fades.
@export_range(0.0, 0.3, 0.005, "suffix:m/s") var drift_speed: float = 0.04

@export_group("Shard")
## Length of the biggest shard.
@export_range(0.0, 0.1, 0.0005, "suffix:m") var size: float = 0.038
## Length of the smallest shard, as a share of size.
@export_range(0.1, 1.0, 0.05) var size_min_share: float = 0.6
## Width of a drop at its round head, as a share of its length.
@export_range(0.1, 1.0, 0.01) var width: float = 0.52
## How sharp the drop's tail towards the hit is: 0 an egg, higher a longer, thinner tail.
@export_range(0.0, 4.0, 0.1) var tail_sharpness: float = 1.8
## How much a shard stretches along its way while it flies fast, in the biggest burst.
@export_range(0.0, 1.5, 0.05) var stretch: float = 0.9
## Size of a shard when it is gone, as a share of its size.
@export_range(0.1, 1.0, 0.05) var size_at_end: float = 0.75
## Colour of the shards and the flash.
@export var color: Color = Color.WHITE

@export_group("Timing")
## How long a shard takes to pop up to its size, overshooting a little.
@export_range(0.01, 0.5, 0.01, "suffix:s") var pop_time: float = 0.12
## How long a shard flies before it stops.
@export_range(0.01, 1.0, 0.01, "suffix:s") var flight_time: float = 0.2
## How long a shard holds still before it fades.
@export_range(0.0, 1.0, 0.01, "suffix:s") var hold_time: float = 0.1
## How long a shard takes to fade out.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_time: float = 0.3

@export_group("Flash")
## A disc that flashes at the hit, under the shards.
@export var has_flash: bool = true
## Radius of the flash when it starts; it grows to twice this as it fades.
@export_range(0.0, 0.1, 0.0005, "suffix:m") var flash_radius: float = 0.0168
## How long the flash lasts.
@export_range(0.01, 0.5, 0.01, "suffix:s") var flash_time: float = 0.07


## How long one shard lives, from the hit to gone.
func get_lifetime() -> float:
	return flight_time + hold_time + fade_time
