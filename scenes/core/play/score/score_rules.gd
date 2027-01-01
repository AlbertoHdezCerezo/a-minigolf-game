class_name ScoreRules
extends RefCounted
## Says what a play is worth: its shots and its time against what the level asks for, and the bumps
## and the air of its best shot. No nodes: the rules run without the scene tree. RULE-08, CODE-04,
## ARC-39.
##
## [codeblock]
## var rules := ScoreRules.new(config)
## var score: LevelScore = rules.score_of(level, 2, 14.5, rules.best_of(replay.shots))
## [/codeblock]

const _TENTHS_PER_SECOND: float = 10.0
## A flight of 0.4 s is four tenths, whatever its last decimals say.
const _ROUNDING: float = 0.001

var _config: ScoreConfig


func _init(config: ScoreConfig) -> void:
	_config = config


## Returns the score of [param level], completed in [param shots] and [param seconds] with
## [param best_shot]. Without one, as when it was lost with its file, there is no style in it.
func score_of(level: Level, shots: int, seconds: float, best_shot: ShotRecording) -> LevelScore:
	var score := LevelScore.new()
	var style: Array[ScorePart] = []
	var lasted: float = 0.0
	if best_shot != null:
		style = _style_parts(best_shot)
		if not best_shot.times.is_empty():
			lasted = best_shot.times[-1]
	var time := ScorePart.new(
		ScorePart.Kind.TIME, _time_points(level, seconds), floorf(seconds), lasted
	)
	var others: int = time.points + LevelScore.sum_of(style)
	# Shots over par take points away, but never below the least.
	var for_shots: int = maxi(_shots_points(level, shots), _config.least - others)
	score.parts.append(ScorePart.new(ScorePart.Kind.SHOTS, for_shots, shots, 0.0))
	score.parts.append_array(style)
	score.parts.append(time)
	return score


## Returns the best shot of [param shots]: the one whose bumps and air are worth the most. Of two
## worth the same it is the later one, which may be the one that was holed. Null when there is none.
func best_of(shots: Array[ShotRecording]) -> ShotRecording:
	var best: ShotRecording = null
	var most: int = -1
	for shot: ShotRecording in shots:
		var style: int = LevelScore.sum_of(_style_parts(shot))
		if style >= most:
			best = shot
			most = style
	return best


func _shots_points(level: Level, shots: int) -> int:
	var under: int = level.par - shots
	return _config.at_par + under * (_config.under_par if under > 0 else _config.over_par)


func _time_points(level: Level, seconds: float) -> int:
	var under: int = maxi(floori(level.target_seconds) - floori(seconds), 0)
	return mini(under * _config.second_under_target, _config.time_most)


## The parts of its bumps and flights, in the order they happened. A bump beyond the most that
## count is no part.
func _style_parts(shot: ShotRecording) -> Array[ScorePart]:
	var parts: Array[ScorePart] = []
	var walls: Array[ShotBump] = []
	var again: int = 0
	for bump: ShotBump in shot.bumps:
		var worth: int = 0
		if walls.any(_is_same_wall.bind(bump)):
			again += 1
			worth = _config.same_wall if again <= _config.same_walls_most else 0
		else:
			walls.append(bump)
			var is_counted: bool = walls.size() <= _config.new_walls_most
			worth = _config.new_wall * walls.size() if is_counted else 0
		if worth > 0:
			parts.append(ScorePart.new(ScorePart.Kind.BUMP, worth, 1.0, bump.seconds))
	for flight: ShotFlight in shot.flights:
		var tenths: int = floori(flight.duration * _TENTHS_PER_SECOND + _ROUNDING)
		var worth: int = tenths * _config.tenth_in_the_air
		if worth > 0:
			var counted: float = tenths / _TENTHS_PER_SECOND
			var landed: float = flight.seconds + flight.duration
			parts.append(ScorePart.new(ScorePart.Kind.FLIGHT, worth, counted, landed))
	parts.sort_custom(func(a: ScorePart, b: ScorePart) -> bool: return a.seconds < b.seconds)
	return parts


## A straight wall is made of many tiles, so it is known by where it stands and how it faces.
func _is_same_wall(known: ShotBump, bump: ShotBump) -> bool:
	if known.normal.angle_to(bump.normal) > deg_to_rad(_config.same_wall_angle):
		return false
	var apart: float = absf(known.normal.dot(bump.place - known.place))
	return apart <= _config.same_wall_distance
