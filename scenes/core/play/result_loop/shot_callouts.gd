class_name ShotCallouts
extends Node2D
## What each dot of a shot says as the ball gets there, written on the hole with an edge round it:
## what it is worth, and what for, such as +50 bump. Bumps and flights fade by themselves; the shots
## and the time stay until the shot lifts off the hole. RULE-08, FRONT-05, ARC-40.

const _BUMP: StringName = &"result.bump"
const _FLIGHT: StringName = &"result.flight"
const _HOLE_IN_ONE: StringName = &"result.hole_in_one"
const _SHOTS: StringName = &"menu.shots"
const _TIME: StringName = &"result.time"
## Where it is written, the best place first: over its dot, under it, beside it or off a corner.
const _SIDES: Array[Vector2] = [
	Vector2.UP,
	Vector2.DOWN,
	Vector2.RIGHT,
	Vector2.LEFT,
	Vector2(1.0, -1.0),
	Vector2(-1.0, -1.0),
	Vector2(1.0, 1.0),
	Vector2(-1.0, 1.0),
]
## How many times further away it may go when there is no room, and what it leaves free around it.
const _REACHES: Array[float] = [1.0, 3.0]
const _ROOM: float = 5.0
## What covering a dot is as bad as, in square pixels of words.
const _DOT_COST: float = 400.0
## How much closer its two lines are than their fonts have them.
const _TIGHTER: float = 5.0
## How long it takes to come in, and to go as the shot lifts off.
const _COMES_IN: float = 0.1
const _LEAVES: float = 0.25

@export var config: ResultConfig
## The number, and the words under it.
@export var number_font: Font
@export var words_font: Font
@export_range(8, 40) var number_size: int = 19
@export_range(8, 40) var words_size: int = 14
## How far from its dot it is written, and how far from the edge of the screen.
@export_range(0.0, 60.0, 0.5, "suffix:px") var gap: float = 11.0
@export_range(0.0, 60.0, 0.5, "suffix:px") var margin: float = 10.0

var _said: Array[_Callout] = []
## Where the dots that say something are now.
var _dots := PackedVector2Array()
var _seconds: float = 0.0
var _leaves_at: float = 0.0


func _draw() -> void:
	for callout: _Callout in _said:
		var seen: float = _opacity_of(callout)
		if seen <= 0.0:
			continue
		var age: float = clampf((_seconds - callout.dot.time) / config.say_pop_time, 0.0, 1.0)
		var grown: float = lerpf(config.say_pop, 1.0, 1.0 - pow(1.0 - age, 3.0))
		draw_set_transform(callout.middle, 0.0, Vector2.ONE * grown)
		var top: float = -callout.size.y / 2.0
		var number_line: float = top + number_font.get_ascent(number_size)
		_write(number_font, number_line, callout.number, number_size, seen)
		var words_line: float = callout.size.y / 2.0 - words_font.get_descent(words_size)
		_write(words_font, words_line, callout.words, words_size, seen)
	draw_set_transform(Vector2.ZERO)


## Gets ready to say what the dots of [param timeline] are worth.
func open(timeline: ResultTimeline) -> void:
	_said.clear()
	_leaves_at = timeline.lift
	for dot: ResultDot in timeline.dots:
		if dot.part == null or dot.part.points == 0:
			continue
		var callout := _Callout.new()
		callout.dot = dot
		callout.number = ("" if dot.part.points < 0 else "+") + NumberText.of(dot.part.points)
		callout.words = words_of(dot.part)
		callout.size = _size_of(callout)
		_said.append(callout)


## Says what the dots say at [param seconds], with each of them at what [param place_of] returns for
## how far along the shot it is.
func show_at(seconds: float, place_of: Callable) -> void:
	_seconds = seconds
	_dots.resize(_said.size())
	for index: int in _said.size():
		_dots[index] = place_of.call(_said[index].dot.share)
	for index: int in _said.size():
		var callout: _Callout = _said[index]
		if _opacity_of(callout) > 0.0:
			callout.middle = _middle_for(callout, _dots[index])
			callout.is_placed = true
	queue_redraw()


## Returns what [param part] is for, in the player's language.
func words_of(part: ScorePart) -> String:
	match part.kind:
		ScorePart.Kind.SHOTS:
			var shots: int = roundi(part.amount)
			if shots == 1:
				return tr(_HOLE_IN_ONE)
			return tr_n(_SHOTS, _SHOTS, shots).format({count = shots})
		ScorePart.Kind.BUMP:
			return tr(_BUMP)
		ScorePart.Kind.FLIGHT:
			return tr(_FLIGHT).format({seconds = "%.1f" % part.amount})
		_:
			return tr(_TIME).format({seconds = floori(part.amount)})


## Says nothing any more.
func clear() -> void:
	_said.clear()
	queue_redraw()


func _opacity_of(callout: _Callout) -> float:
	var age: float = _seconds - callout.dot.time
	var seen: float = clampf(age / _COMES_IN, 0.0, 1.0)
	if callout.dot.is_style():
		seen *= 1.0 - clampf((age - config.say_time) / config.say_fade, 0.0, 1.0)
	return seen * (1.0 - clampf((_seconds - _leaves_at) / _LEAVES, 0.0, 1.0))


## Where the least is written already, near its dot. It stays on the side it began.
func _middle_for(callout: _Callout, at: Vector2) -> Vector2:
	if not callout.is_placed:
		var least: float = INF
		for reach: float in _REACHES:
			for side: Vector2 in _SIDES:
				var away: Vector2 = side * (Vector2.ONE * gap * reach + callout.size / 2.0)
				var taken: float = _taken_at(_kept_on_screen(at + away, callout.size), callout)
				if taken < least:
					least = taken
					callout.away = away
	return _kept_on_screen(at + callout.away, callout.size)


func _kept_on_screen(middle: Vector2, size: Vector2) -> Vector2:
	var half: Vector2 = size / 2.0 + Vector2.ONE * margin
	return middle.clamp(half, half.max(get_viewport_rect().size - half))


## Returns how much [param callout] would cover of what is written already and of the dots, in the
## middle of [param middle], in square pixels.
func _taken_at(middle: Vector2, callout: _Callout) -> float:
	var area := Rect2(middle - callout.size / 2.0, callout.size).grow(_ROOM)
	var taken: float = 0.0
	for other: _Callout in _said:
		if other != callout and other.is_placed and _opacity_of(other) > 0.0:
			var others := Rect2(other.middle - other.size / 2.0, other.size)
			taken += area.intersection(others).get_area()
	for dot: Vector2 in _dots:
		if area.has_point(dot):
			taken += _DOT_COST
	return taken


func _size_of(callout: _Callout) -> Vector2:
	var number: float = _width_of(number_font, callout.number, number_size)
	var words: float = _width_of(words_font, callout.words, words_size)
	var height: float = number_font.get_height(number_size) + words_font.get_height(words_size)
	return Vector2(maxf(number, words), height - _TIGHTER)


func _width_of(font: Font, text: String, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _write(font: Font, down: float, text: String, font_size: int, seen: float) -> void:
	var at := Vector2(-_width_of(font, text, font_size) / 2.0, down)
	var edge := Color(config.say_edge_color, seen)
	# The outline is drawn half of its size out of the letters.
	var width: int = roundi(config.say_edge * 2.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, width, edge)
	var ink := Color(config.hole_ink, seen)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, ink)


## What one dot says, and where.
class _Callout:
	extends RefCounted
	var dot: ResultDot
	var number: String
	var words: String
	var size: Vector2
	var middle: Vector2
	## From its dot to its middle.
	var away: Vector2
	var is_placed: bool = false
