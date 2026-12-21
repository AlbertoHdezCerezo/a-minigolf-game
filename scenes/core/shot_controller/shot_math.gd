class_name ShotMath
extends RefCounted
## Pure maths that turns a pull-back into a shot. SHOT-01, SHOT-02, ARC-12.


## Returns whether a release at [param pull_distance] metres shoots: past the cancel distance.
static func is_armed(pull_distance: float, config: ShotConfig) -> bool:
	return pull_distance > config.cancel_distance


## Returns the power of a pull of [param pull_distance] metres: 0 up to the cancel distance,
## rising to 1 at the max-power distance, then staying at 1. With a max-power distance tuned
## down to the cancel distance or below it, every armed pull has full power.
static func power(pull_distance: float, config: ShotConfig) -> float:
	if config.max_power_distance <= config.cancel_distance:
		return 1.0 if is_armed(pull_distance, config) else 0.0
	var share: float = inverse_lerp(
		config.cancel_distance, config.max_power_distance, pull_distance
	)
	return pow(clampf(share, 0.0, 1.0), config.power_exponent)


## Returns the velocity a shot along [param direction] gives the ball at [param power], 0 to 1.
static func launch_velocity(direction: Vector3, power: float, config: ShotConfig) -> Vector3:
	return direction * power * config.max_speed
