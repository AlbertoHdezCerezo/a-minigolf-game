class_name ResultTune
extends RefCounted
## What the end of a level sounds like: each dot a note higher than the one before, the same notes
## again as the line straightens, a chord as the score lands, and a run upwards for a new best. A
## failed level ends on two low notes. It has a clock of its own, so a player who does not wait
## still hears how it ends. FRONT-05, ARC-40.
##
## [codeblock]
## tune.advance(delta)
## var cue: ResultCue = tune.take_due()
## [/codeblock]

const _DOTS: Array[int] = [60, 62, 65, 67, 69, 72]
const _FLIGHT: int = 72
const _CHORD: Array[int] = [53, 60, 65, 69]
const _RUN: Array[int] = [72, 77, 81, 84]
const _FAILED: Array[int] = [57, 53]
## How loud each of them is.
const _DOT_VOLUME: float = 0.3
const _LINE_VOLUME: float = 0.26
const _CHORD_VOLUME: float = 0.18
const _BEST_VOLUME: float = 0.28
const _FAILED_VOLUME: float = 0.21
## The notes of the line begin this long after it lifts off, and fill this long.
const _LINE_AFTER: float = 0.1
const _LINE_LASTS: float = 0.7
## From one note of the chord to the next, of the run, and of a failed level.
const _CHORD_STEP: float = 0.03
const _RUN_AFTER: float = 0.45
const _RUN_STEP: float = 0.085
const _FAILED_AFTER: float = 0.5
const _FAILED_STEP: float = 0.22

var _cues: Array[ResultCue] = []
var _next: int = 0
var _seconds: float = 0.0
## Where the end of it begins.
var _final: float


## The tune of [param timeline]; [param is_new_best] when its score beats the ones before.
func _init(timeline: ResultTimeline, is_new_best: bool) -> void:
	if timeline.is_failed:
		_final = timeline.lift + _FAILED_AFTER
		_add_notes(_FAILED, _final, _FAILED_STEP, _FAILED_VOLUME)
		return
	_final = timeline.final
	var notes: Array[int] = _add_dots(timeline)
	_cues.append(ResultCue.new(ResultCue.Kind.THUD, timeline.done))
	if not notes.is_empty():
		_add_notes(notes, timeline.lift + _LINE_AFTER, _LINE_LASTS / notes.size(), _LINE_VOLUME)
	_add_notes(_CHORD, _final, _CHORD_STEP, _BEST_VOLUME if is_new_best else _CHORD_VOLUME)
	if is_new_best:
		_add_notes(_RUN, _final + _RUN_AFTER, _RUN_STEP, _BEST_VOLUME)


## Lets [param delta] seconds go by.
func advance(delta: float) -> void:
	_seconds += delta


## Returns the next sound whose time has come, or null when there is none.
func take_due() -> ResultCue:
	if _next >= _cues.size() or _cues[_next].time > _seconds:
		return null
	_next += 1
	return _cues[_next - 1]


## Leaves out everything before its end, which begins now unless it already has.
func skip_to_end() -> void:
	_seconds = maxf(_seconds, _final)
	while _next < _cues.size() and _cues[_next].time < _final:
		_next += 1


## Returns the notes of its dots, in order.
func _add_dots(timeline: ResultTimeline) -> Array[int]:
	var notes: Array[int] = []
	var bumps: int = 0
	for dot: ResultDot in timeline.dots:
		if not dot.is_style():
			continue
		var pitch: int = _FLIGHT
		if not dot.is_flight():
			_cues.append(ResultCue.new(ResultCue.Kind.KNOCK, dot.time))
			pitch = _DOTS[mini(bumps, _DOTS.size() - 1)]
			bumps += 1
		_cues.append(ResultCue.new(ResultCue.Kind.NOTE, dot.time, pitch, _DOT_VOLUME))
		notes.append(pitch)
	return notes


func _add_notes(pitches: Array[int], from: float, step: float, volume: float) -> void:
	for index: int in pitches.size():
		_cues.append(
			ResultCue.new(ResultCue.Kind.NOTE, from + index * step, pitches[index], volume)
		)
