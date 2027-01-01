class_name ResultPagePrint
extends PaperPrint
## What is written on the page at the end of a level: the score, which climbs and lands over the
## line, and that it is a new best; or, for a failed level, what ran out. RULE-08, FRONT-05, ARC-40.

## How long the score takes to come in as the ball sets off.
const _COMES_IN: float = 0.2

@export var config: ResultConfig

## How much of it shows, from 0 to 1: it fades before the page turns.
var shown: float = 1.0

var _timeline: ResultTimeline
var _is_new_best: bool = false
## What shows now, so it is drawn again only when that changes.
var _drawn: Array = []

@onready var _score: Label = %Score
@onready var _new_best: Label = %NewBest
@onready var _failed: FittedLabel = %Failed


## Is the page of [param timeline]. A failed level says [param failed_words], a translation key.
func open(timeline: ResultTimeline, is_new_best: bool, failed_words: String) -> void:
	_timeline = timeline
	_is_new_best = is_new_best and not timeline.is_failed
	_failed.write(failed_words)
	shown = 1.0
	_drawn = []


## Shows the page as it is at [param seconds].
func show_at(seconds: float) -> void:
	var score: int = _timeline.score_at(seconds)
	var landing: float = _timeline.landing_at(seconds)
	var size_now: float = lerpf(config.climbing_size, 1.0, landing) * (1.0 + _pop_at(seconds))
	var comes_in: float = clampf(seconds - _timeline.start, 0.0, _COMES_IN) / _COMES_IN
	var seen: float = comes_in * lerpf(config.climbing_opacity, 1.0, landing) * shown
	var best_seen: float = _words_at(seconds, _timeline.rest + config.new_best_after)
	var failed_seen: float = _words_at(seconds, _timeline.lift + config.failed_words_after)
	var now: Array = [score, size_now, seen, best_seen, failed_seen]
	if now == _drawn:
		return
	_drawn = now
	_score.text = NumberText.of(score)
	_score.scale = Vector2.ONE * size_now
	_score.modulate.a = 0.0 if _timeline.is_failed else seen
	_new_best.modulate.a = best_seen if _is_new_best else 0.0
	_failed.modulate.a = failed_seen if _timeline.is_failed else 0.0
	refresh()


func _pop_at(seconds: float) -> float:
	var since: float = (seconds - _timeline.final) / config.pop_time
	return config.pop * pow(1.0 - since, 3.0) if since >= 0.0 and since < 1.0 else 0.0


func _words_at(seconds: float, from: float) -> float:
	return clampf((seconds - from) / config.words_time, 0.0, 1.0) * shown
