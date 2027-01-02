class_name CameraZoom
extends RefCounted
## How far the view is zoomed, with the zoom it eases to, and how much it has left the middle
## of the hole for what it centres on. The zoom goes from [member zoom_min] to
## [member CameraConfig.zoom_max], 1 being the whole hole; a pinch may pass either end by
## [member CameraConfig.zoom_overshoot] until it settles. It eases how many metres the screen
## shows, not the zoom itself, so the hole grows at an even pace. SCN-03, SCN-08, ARC-06.

## The view is settled once it is this close to its target.
const CLOSE_ENOUGH: float = 0.0005

## The closest zoom, the easing time, how far a pinch may pass an end and the zoom the view
## is centred by.
var config: CameraConfig
## The furthest zoom: below 1 the hole shows smaller than the screen lets it.
var zoom_min: float = 1.0

## How far the view is zoomed now: 1 shows the whole hole, 2 shows it twice as large.
var zoom: float:
	get:
		return 1.0 / _scale
## The zoom the view is easing to.
var target_zoom: float:
	get:
		return 1.0 / _target_scale
## How much the view has left the middle of the hole for what it centres on: 0 at the whole
## hole, 1 from [member CameraConfig.zoom_centred_at] on, or from the closest zoom when that
## is nearer, smooth in between.
var centring: float:
	get:
		if zoom <= 1.0:
			return 0.0
		return smoothstep(1.0, minf(config.zoom_centred_at, config.zoom_max), zoom)

## The share of the whole hole's metres the screen shows: one over the zoom.
var _scale: float = 1.0
var _target_scale: float = 1.0


func _init(camera_config: CameraConfig) -> void:
	config = camera_config


## Zooms by [param factor], above 1 to zoom in.
func zoom_by(factor: float) -> void:
	if factor <= 0.0:
		return
	var reach: float = 1.0 + config.zoom_overshoot
	_target_scale = clampf(
		_target_scale / factor, 1.0 / (config.zoom_max * reach), reach / zoom_min
	)


## Brings a zoom that passed an end back to it, as when the fingers lift.
func settle() -> void:
	_target_scale = clampf(_target_scale, 1.0 / config.zoom_max, 1.0 / zoom_min)


## Heads back to the whole hole. With [param is_eased] off, it is there at once.
func reset(is_eased: bool = true) -> void:
	_target_scale = 1.0
	if not is_eased:
		_scale = 1.0


## Returns how much of the way to a target the easing covers in [param delta] seconds, from
## 0 to 1: the same whether the time comes in one frame or in many.
func ease_weight(delta: float) -> float:
	if config.zoom_smoothing_time <= 0.0:
		return 1.0
	return 1.0 - exp(-delta / config.zoom_smoothing_time)


## Moves the zoom towards its target for [param delta] seconds. Returns whether it still has
## some way to go.
func step(delta: float) -> bool:
	_scale = lerpf(_scale, _target_scale, ease_weight(delta))
	if absf(_scale - _target_scale) < CLOSE_ENOUGH:
		_scale = _target_scale
		return false
	return true
