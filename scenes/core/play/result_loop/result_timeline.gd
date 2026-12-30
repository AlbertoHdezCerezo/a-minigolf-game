class_name ResultTimeline
extends RefCounted
## When everything happens at the end of a level, worked out from its recorded shot and its score:
## the ball runs the shot and leaves its dots, the shot lifts off the hole and straightens, and the
## final score lands. Times are seconds since the end began to show. It draws nothing and needs no
## nodes. FRONT-05, RULE-08, ARC-40.

## The way of the shot, from the tee to its end, cut into pieces about as long as each other, and
## how far along it each point is, from 0 to 1.
var points := PackedVector3Array()
var shares := PackedFloat32Array()
## The dots, in order: the first at the tee and the last where the shot ended.
var dots: Array[ResultDot] = []
## The parts of the way that were flown: from where to where along it, from 0 to 1.
var flights: Array[Vector2] = []
## When the ball sets off and when it is there.
var start: float
var done: float
## When the shot begins to lift off the hole, when the final score lands and when all is in place.
var lift: float
var final: float
var rest: float
## The score it ends with; 0 for a failed level.
var total: int = 0
## Whether it is the end of a failed level, which has no score.
var is_failed: bool

var _config: ResultConfig
## How long the ball would run if no dot had to wait for the one before.
var _run: float
## When it would then be at each dot, from 0 to 1 of the run.
var _plain: PackedFloat32Array


## The end of a level with [param score], or of a failed one without. [param recording] is the shot
## it shows.
func _init(recording: ShotRecording, score: LevelScore, config: ResultConfig) -> void:
	_config = config
	is_failed = score == null
	total = score.total() if score != null else 0
	var way := _Way.new(recording)
	_put_dots(way, score)
	_put_flights(way, recording)
	_cut(way)
	_set_times()


## Returns how far along the shot the ball is at [param time], from 0 to 1.
func ball_at(time: float) -> float:
	if time <= start:
		return 0.0
	if time >= done:
		return 1.0
	var next: int = 1
	while dots[next].time < time:
		next += 1
	var between: float = inverse_lerp(dots[next - 1].time, dots[next].time, time)
	var run: float = lerpf(_plain[next - 1], _plain[next], between)
	return (1.0 + _config.slowing) * run - _config.slowing * run * run


## Returns how straight the point [param share] along the shot is at [param time]: 0 on the hole,
## 1 on the line.
func straight_at(time: float, share: float) -> float:
	var since: float = time - lift - _config.straighten_spread * share
	var way: float = clampf(since / _config.straighten, 0.0, 1.0)
	return way * way * way * (way * (6.0 * way - 15.0) + 10.0)


## Returns the score to show at [param time]. It climbs with the ball by what its bumps and its air
## are worth; the shots and the time come with the line.
func score_at(time: float) -> int:
	if time >= final:
		return total
	var climbed: float = 0.0
	for index: int in range(1, dots.size() - 1):
		var from: float = dots[index - 1].time
		var on_its_way: float = clampf(inverse_lerp(from, dots[index].time, time), 0.0, 1.0)
		climbed += dots[index].part.points * on_its_way
	return roundi(lerpf(climbed, total, landing_at(time)))


## Returns how far the final score has landed at [param time], from 0 to 1.
func landing_at(time: float) -> float:
	var way: float = clampf(inverse_lerp(lift, final, time), 0.0, 1.0)
	return way * way * way


func _put_dots(way: _Way, score: LevelScore) -> void:
	if score == null:
		dots = [ResultDot.new(0.0), ResultDot.new(1.0)]
		return
	for part: ScorePart in score.parts:
		match part.kind:
			ScorePart.Kind.SHOTS:
				dots.append(ResultDot.new(0.0, part))
			ScorePart.Kind.TIME:
				dots.append(ResultDot.new(1.0, part))
			_:
				dots.append(ResultDot.new(way.share_at(part.seconds), part))


func _put_flights(way: _Way, recording: ShotRecording) -> void:
	if recording == null:
		return
	for flight: ShotFlight in recording.flights:
		var landed: float = flight.seconds + flight.duration
		flights.append(Vector2(way.share_at(flight.seconds), way.share_at(landed)))


## Every dot and both ends of every flight are points of the way, so the line passes through them.
func _cut(way: _Way) -> void:
	var cuts: Array[float] = []
	for piece: int in _config.pieces + 1:
		cuts.append(float(piece) / _config.pieces)
	for dot: ResultDot in dots:
		cuts.append(dot.share)
	for flight: Vector2 in flights:
		cuts.append_array([flight.x, flight.y])
	cuts.sort()
	for share: float in cuts:
		if shares.is_empty() or share > shares[-1]:
			shares.append(share)
			points.append(way.point_at(shares[-1]))


func _set_times() -> void:
	var on_the_way: int = dots.size() - 2
	var run: float = _config.run + _config.run_per_dot * on_the_way
	_run = clampf(run, _config.run_ends.x, _config.run_ends.y)
	start = _config.start
	var before: float = -INF
	for dot: ResultDot in dots:
		var plain: float = _run_to(dot.share)
		_plain.append(plain)
		dot.time = maxf(start + plain * _run, before + _config.dot_gap)
		before = dot.time
	done = before
	lift = done + (_config.failed_stay if is_failed else _config.stay)
	final = lift + _config.final
	rest = lift + _config.rest


## Returns when a ball that slows down is [param share] along its way, from 0 to 1.
func _run_to(share: float) -> float:
	var slowing: float = _config.slowing
	if is_zero_approx(slowing):
		return share
	var push: float = 1.0 + slowing
	return (push - sqrt(maxf(push * push - 4.0 * slowing * share, 0.0))) / (2.0 * slowing)


## The way of a recorded shot, measured along itself.
class _Way:
	extends RefCounted
	var _points: PackedVector3Array
	var _times: PackedFloat32Array
	## How far along the whole way each point is, from 0 to 1.
	var _shares := PackedFloat32Array()

	func _init(recording: ShotRecording) -> void:
		if recording != null:
			_points = recording.points
			_times = recording.times
		var length: float = 0.0
		for index: int in _points.size():
			if index > 0:
				length += _points[index].distance_to(_points[index - 1])
			_shares.append(length)
		if length > 0.0:
			for index: int in _shares.size():
				_shares[index] /= length

	func share_at(seconds: float) -> float:
		var next: int = _times.bsearch(seconds)
		if next == 0 or _times.is_empty():
			return 0.0
		if next >= _times.size():
			return 1.0
		var between: float = inverse_lerp(_times[next - 1], _times[next], seconds)
		return lerpf(_shares[next - 1], _shares[next], between)

	func point_at(share: float) -> Vector3:
		if _points.is_empty():
			return Vector3.ZERO
		var next: int = _shares.bsearch(share)
		if next == 0:
			return _points[0]
		if next >= _points.size():
			return _points[-1]
		var from: float = _shares[next - 1]
		var to: float = _shares[next]
		var between: float = 0.0 if is_equal_approx(from, to) else inverse_lerp(from, to, share)
		return _points[next - 1].lerp(_points[next], between)
