class_name BallSparkLayout
extends RefCounted
## Where one drop of a burst goes: its place in the fan, how far it flies, how long it is and
## how much its way bends. A burst is laid out as a fan of these, made from the config. BALL-07.

## Drops a burst can have, at most.
const MAX_SPARKS: int = 8
## How far a drop's angle strays from its even place in the fan, in radians.
const ANGLE_JITTER: float = 0.125
## The least and the most a drop's start distance is, as shares of the set one, at full
## randomness.
const START_SHARE_MIN: float = 0.6
const START_SHARE_MAX: float = 1.4
## The same for the distance it flies.
const TRAVEL_SHARE_MIN: float = 0.5
const TRAVEL_SHARE_MAX: float = 1.5
## The shortest a drop flies, as a share of the burst's reach.
const TRAVEL_SHARE_FLOOR: float = 0.1

## Which drop of the burst this is, from 0, and how many the burst has.
var spark_index: int
var spark_count: int
## 0 for the softest burst that shows, 1 for a full one.
var burst_strength: float
## The drop's way off the fan's middle, in radians.
var fan_angle: float
## The drop's length, in metres.
var length: float
## Metres from the hit to the drop's middle when it starts.
var start_offset: float
## Metres the drop flies.
var travel: float
## How much the drop's way bends during its flight, in radians.
var curve: float


func _init(index: int, count: int) -> void:
	spark_index = index
	spark_count = count


## The drops of one burst: more of them, longer and flying further the stronger it is.
static func from_config(
	config: BallBounceParticlesConfig, strength: float, random: RandomNumberGenerator
) -> Array[BallSparkLayout]:
	var layouts: Array[BallSparkLayout] = []
	var count: int = _count_for(config, strength)
	for index: int in count:
		var layout: BallSparkLayout = BallSparkLayout.new(index, count)
		layout._apply_config(config, strength, random)
		layouts.append(layout)
	return layouts


static func _count_for(config: BallBounceParticlesConfig, strength: float) -> int:
	var count: float = lerpf(config.amount_soft, config.amount_hard, strength)
	return clampi(roundi(count), 1, MAX_SPARKS)


## Each number takes its turn at the randomness, and the start offset needs the length: the
## order is part of what a seed gives.
func _apply_config(
	config: BallBounceParticlesConfig, strength: float, random: RandomNumberGenerator
) -> void:
	burst_strength = strength
	fan_angle = _get_fan_angle(config, random)
	length = _get_length(config, random)
	start_offset = _get_start_offset(config, random)
	travel = _get_travel(config, random)
	curve = deg_to_rad(config.curve_degrees) * random.randf_range(-1.0, 1.0)


## The drop's even place across the spread, nudged a little so the fan isn't regular. A lone
## drop goes up the middle.
func _get_fan_angle(config: BallBounceParticlesConfig, random: RandomNumberGenerator) -> float:
	var place_in_fan: float = 0.5
	if spark_count > 1:
		place_in_fan = float(spark_index) / (spark_count - 1)
	var even_angle: float = (place_in_fan - 0.5) * deg_to_rad(config.spread_degrees)
	return even_angle + random.randf_range(-1.0, 1.0) * ANGLE_JITTER


func _get_length(config: BallBounceParticlesConfig, random: RandomNumberGenerator) -> float:
	var longest: float = config.size * lerpf(config.soft_size_share, 1.0, burst_strength)
	return longest * lerpf(config.size_min_share, 1.0, random.randf())


## Half the drop's length further out than the start distance, so its tail sits on it.
func _get_start_offset(config: BallBounceParticlesConfig, random: RandomNumberGenerator) -> float:
	var share: float = _get_distance_share(config, START_SHARE_MIN, START_SHARE_MAX, random)
	return config.start_distance * maxf(0.0, share) + length * 0.5


func _get_travel(config: BallBounceParticlesConfig, random: RandomNumberGenerator) -> float:
	var reach: float = config.distance * lerpf(config.soft_distance_share, 1.0, burst_strength)
	var share: float = _get_distance_share(config, TRAVEL_SHARE_MIN, TRAVEL_SHARE_MAX, random)
	return reach * maxf(TRAVEL_SHARE_FLOOR, share)


## 1 with no distance randomness; anywhere from lowest to highest at full randomness.
func _get_distance_share(
	config: BallBounceParticlesConfig, lowest: float, highest: float, random: RandomNumberGenerator
) -> float:
	var share: float = lerpf(lowest, highest, random.randf())
	return lerpf(1.0, share, config.distance_randomness)
