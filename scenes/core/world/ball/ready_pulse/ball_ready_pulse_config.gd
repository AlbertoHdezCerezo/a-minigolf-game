class_name BallReadyPulseConfig
extends EditableConfig
## The cue that the ball can be hit again, read by its feedback channel: the ball swells and
## settles back with a small bounce, and a faint echo of it grows out of the ball and fades.
## It also says how big the pop and the echo are at any point of the cue. BALL-09, ART-03.

## How late in the cue the pop is eased onto the ball's own size: higher is later.
const _SETTLE_SHARPNESS: float = 4.0

@export_group("Cue")
## How long the whole cue takes.
@export_range(0.1, 2.0, 0.01, "suffix:s") var duration: float = 0.8
## The colour of the echo.
@export var color: Color = Color.WHITE

@export_group("Pop")
## How much the ball swells at the most, as a share of its size.
@export_range(0.0, 0.6, 0.01) var pop_size: float = 0.25
## How fast the bounce dies away: higher settles sooner.
@export_range(1.0, 12.0, 0.1) var pop_damping: float = 5.0
## How many times the ball swings past its size over the cue.
@export_range(0.25, 3.0, 0.25) var pop_bounces: float = 1.25

@export_group("Echo")
## When the echo leaves the ball, as a share of the cue: about when the pop peaks.
@export_range(0.0, 0.9, 0.01) var echo_start: float = 0.16
## How big the echo gets, in ball sizes.
@export_range(1.0, 6.0, 0.05) var echo_reach: float = 2.9
## How solid the echo's edge is as it leaves the ball; it fades to nothing from there.
@export_range(0.0, 1.0, 0.01) var echo_opacity: float = 0.75
## How clear the echo is at the ball, from where it brightens to its edge: 0 is an even fill,
## 1 is fully clear at the ball.
@export_range(0.0, 1.0, 0.01) var echo_gradient: float = 1.0


## Returns the ball's size at `progress` through the cue, 0 to 1, as a share of its own: a
## spring that swells to 1 + pop_size, swings back past 1 and is back at 1 as the cue ends.
func pop_scale_at(progress: float) -> float:
	var swing: float = TAU * pop_bounces
	var peak_at: float = atan2(swing, pop_damping) / swing
	var peak: float = _spring_at(peak_at)
	if peak <= 0.0:
		return 1.0
	return 1.0 + pop_size * _spring_at(clampf(progress, 0.0, 1.0)) / peak


## Whether the echo has left the ball at `progress` through the cue.
func _has_echo_at(progress: float) -> bool:
	return progress >= echo_start and progress < 1.0


## Returns the echo's radius at `progress` through the cue, for a ball of `ball_radius`: it
## leaves at the swollen ball's size, grows fast and slows down to echo_reach.
func echo_radius_at(progress: float, ball_radius: float) -> float:
	var grown: float = 1.0 - pow(1.0 - _echo_progress_at(progress), 3.0)
	var start: float = 1.0 + pop_size
	return ball_radius * lerpf(start, maxf(echo_reach, start), grown)


## Returns how solid the echo is at `progress` through the cue: nothing before it leaves the
## ball, echo_opacity as it leaves, fading evenly to nothing at the end.
func echo_opacity_at(progress: float) -> float:
	if not _has_echo_at(progress):
		return 0.0
	return echo_opacity * (1.0 - _echo_progress_at(progress))


## How far through its own life the echo is, 0 to 1.
func _echo_progress_at(progress: float) -> float:
	return clampf(inverse_lerp(echo_start, 1.0, progress), 0.0, 1.0)


## A swing that dies away, and is gone by the end of the cue whatever its tuning.
func _spring_at(progress: float) -> float:
	var swing: float = exp(-pop_damping * progress) * sin(TAU * pop_bounces * progress)
	return swing * (1.0 - pow(progress, _SETTLE_SHARPNESS))
