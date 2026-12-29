class_name TideTransition
extends LevelTransition
## The hole sinks into the fog until only the sky is left; the sky turns into the next one, and
## the next hole rises out of the fog, as the first one does when the game opens. Nothing moves in
## the world: only the picture of the hole and the fog do. A hole in a place without fog, or with
## one that hides only a part, has nothing to sink into: it stays where it is and fades. FLOW-07,
## ARC-34.

## Its times.
@export var config: TideTransitionConfig


func _leave(tween: Tween) -> void:
	tween.tween_method(_level_loop.show_hud, 1.0, 0.0, config.hud_out_time)
	var depth: float = _depth_to_hide(_level_loop.hole)
	if depth > 0.0:
		(
			tween
			. parallel()
			. tween_method(_level_loop.hole.show_sunk, 0.0, depth, config.sink_time)
			. set_trans(Tween.TRANS_CUBIC)
			. set_ease(Tween.EASE_IN)
		)


func _arrive(tween: Tween) -> void:
	var depth: float = _depth_to_hide(_level_loop.hole)
	_level_loop.hole.show_sunk(depth)
	tween.tween_property(snapshot, ^"opacity", 0.0, config.sky_time)
	(
		tween
		. parallel()
		. tween_method(_level_loop.hole.show_sunk, depth, 0.0, config.rise_time)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	tween.parallel().tween_method(_level_loop.show_hud, 0.0, 1.0, config.hud_in.y).set_delay(
		config.hud_in.x
	)


func _settle() -> void:
	_level_loop.hole.show_sunk(0.0)


## Returns how far [param hole] has to sink for the fog to close over the whole of it, in metres.
func _depth_to_hide(hole: Hole) -> float:
	if hole.biome == null or hole.biome.fog == null or hole.biome.sky == null:
		return 0.0
	# A fog that hides only a part of what is in it would show the hole go.
	if hole.biome.fog.strength < 1.0:
		return 0.0
	var top: float = hole.build.to_global(hole.build.playing_bounds.end).y
	return maxf(top + config.clearance - hole.biome.fog.bottom, 0.0)
