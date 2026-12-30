class_name ShotTrace
extends Node2D
## A shot drawn as the ball runs it: a line, dotted where it flew, with a dot for all it got points
## for, an empty ring where a flight landed, a ball at its head, and a small flag at its end once it
## lifts off. Whoever holds it says when it is and where each point of the shot shows, so the same
## drawing is on the hole, on its way and on the page. FRONT-05, ARC-40.

## How far the flag's cloth reaches, and how high it is, as shares of the pole.
const _CLOTH: Vector2 = Vector2(0.52, 0.36)
const _POLE_WIDTH_SHARE: float = 0.8
const _FLIGHT_DOT_SHARE: float = 0.85
const _RING_WIDTH_SHARE: float = 0.7
## The flag stands up over this share of the time the line takes.
const _FLAG_GROWS: float = 0.2

@export var config: ResultConfig

## The shot it draws; null for none.
var timeline: ResultTimeline

## What it is drawn in.
var ink: Color = Color.WHITE
## How wide its line is, as a share of its width over the hole.
var width_share: float = 1.0

var _seconds: float = 0.0
var _points: PackedVector2Array
## Used again for each part of the line.
var _part := PackedVector2Array()
## Where the flights drawn so far landed: a ring, which the line leaves empty.
var _rings := PackedVector2Array()


func _draw() -> void:
	if timeline == null or _points.is_empty() or _seconds < timeline.start:
		return
	var head: float = timeline.ball_at(_seconds)
	_find_rings()
	_draw_line(head)
	for dot: ResultDot in timeline.dots:
		if _seconds >= dot.time:
			_draw_dot(dot)
	if _seconds >= timeline.lift:
		_draw_flag()
	elif _seconds < timeline.done:
		draw_circle(_point_at(head), config.ball_radius, config.ball_color, true, -1.0, true)


## Draws the shot as it is at [param seconds], with the points of its timeline at [param points].
func show_at(seconds: float, points: PackedVector2Array) -> void:
	_seconds = seconds
	_points = points
	queue_redraw()


## Draws nothing until it is given another moment.
func clear() -> void:
	timeline = null
	queue_redraw()


func _line_width() -> float:
	return config.line_width * width_share


func _draw_line(head: float) -> void:
	var from: float = 0.0
	for flight: Vector2 in timeline.flights:
		_draw_ground(from, minf(flight.x, head))
		_draw_flight(flight.x, minf(flight.y, head))
		from = flight.y
	_draw_ground(from, head)


func _draw_ground(from: float, to: float) -> void:
	if to <= from:
		return
	_part.clear()
	var last: Vector2 = _point_at(from)
	for index: int in timeline.shares.size():
		if timeline.shares[index] > from and timeline.shares[index] < to:
			_run(last, _points[index])
			last = _points[index]
	_run(last, _point_at(to))
	_draw_part()


## Takes the line from [param from] to [param to], but for what is inside a ring.
func _run(from: Vector2, to: Vector2) -> void:
	for ring: Vector2 in _rings:
		var inside: Vector2 = _inside(from, to, ring)
		if inside.x >= inside.y:
			continue
		if inside.x > 0.0:
			_reach(from, from.lerp(to, inside.x))
		_draw_part()
		if inside.y < 1.0:
			_reach(from.lerp(to, inside.y), to)
		return
	_reach(from, to)


func _reach(from: Vector2, to: Vector2) -> void:
	if _part.is_empty():
		_part.append(from)
	_part.append(to)


func _draw_part() -> void:
	if _part.size() > 1:
		draw_polyline(_part, ink, _line_width(), true)
	_part.clear()


## Returns from where to where the way from [param from] to [param to] is inside [param ring], as
## shares of it. The first is not under the second when it never is.
func _inside(from: Vector2, to: Vector2, ring: Vector2) -> Vector2:
	var way: Vector2 = to - from
	var off: Vector2 = from - ring
	var long: float = way.length_squared()
	var half: float = off.dot(way)
	var apart: float = half * half - long * (off.length_squared() - pow(_ring_radius(), 2.0))
	if long <= 0.0 or apart <= 0.0:
		return Vector2.ZERO
	var reach: float = sqrt(apart)
	return (Vector2(-half - reach, -half + reach) / long).clampf(0.0, 1.0)


func _draw_flight(from: float, to: float) -> void:
	if to <= from:
		return
	var last: Vector2 = _point_at(from)
	var left: float = 0.0
	for index: int in timeline.shares.size():
		var share: float = timeline.shares[index]
		if share <= from:
			continue
		var here: Vector2 = _point_at(minf(share, to))
		var length: float = last.distance_to(here)
		while left <= length and length > 0.0:
			var at: Vector2 = last.lerp(here, left / length)
			if not _is_in_a_ring(at):
				draw_circle(at, _line_width() / 2.0, ink, true, -1.0, true)
			left += config.flight_step
		left -= length
		last = here
		if share >= to:
			return


func _find_rings() -> void:
	_rings.clear()
	for dot: ResultDot in timeline.dots:
		if dot.is_flight() and _seconds >= dot.time:
			_rings.append(_point_at(dot.share))


func _ring_radius() -> float:
	return config.dot_radius * _FLIGHT_DOT_SHARE


## Whether a dot of the line at [param at] would touch the inside of a ring.
func _is_in_a_ring(at: Vector2) -> bool:
	for ring: Vector2 in _rings:
		if at.distance_to(ring) < _ring_radius() + _line_width() / 2.0:
			return true
	return false


func _draw_dot(dot: ResultDot) -> void:
	var at: Vector2 = _point_at(dot.share)
	if dot.is_flight():
		draw_circle(at, _ring_radius(), ink, false, _line_width() * _RING_WIDTH_SHARE, true)
	else:
		draw_circle(at, config.dot_radius, ink, true, -1.0, true)
	var age: float = (_seconds - dot.time) / config.ring_time
	if age < 1.0:
		var grown: float = 1.0 - pow(1.0 - age, 3.0)
		var ring := Color(ink, ink.a * (1.0 - age))
		var radius: float = lerpf(config.dot_radius, config.ring_radius, grown)
		draw_circle(at, radius, ring, false, _line_width() * _RING_WIDTH_SHARE, true)


func _draw_flag() -> void:
	var way: float = inverse_lerp(timeline.lift, timeline.rest, _seconds)
	var size: float = config.flag_height * clampf(way / _FLAG_GROWS, 0.0, 1.0)
	var lean: float = -deg_to_rad(config.flag_lean) * sin(PI * clampf(way, 0.0, 1.0))
	var foot: Vector2 = _point_at(1.0)
	var up: Vector2 = Vector2.UP.rotated(lean) * size
	var out: Vector2 = Vector2.RIGHT.rotated(lean) * size
	draw_line(foot, foot + up, ink, _line_width() * _POLE_WIDTH_SHARE, true)
	if size < 1.0:
		return
	var tip: Vector2 = foot + up * (1.0 - _CLOTH.y / 2.0) + out * _CLOTH.x
	draw_colored_polygon([foot + up, tip, foot + up * (1.0 - _CLOTH.y)], config.flag_color)


## Returns where the point [param share] along the shot shows.
func _point_at(share: float) -> Vector2:
	var next: int = timeline.shares.bsearch(share)
	if next == 0:
		return _points[0]
	if next >= _points.size():
		return _points[-1]
	var from: float = timeline.shares[next - 1]
	return _points[next - 1].lerp(_points[next], inverse_lerp(from, timeline.shares[next], share))
