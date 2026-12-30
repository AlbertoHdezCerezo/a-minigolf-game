class_name FadeTransition
extends LevelTransition
## One hole fades into the next, each in its place: nothing moves. It is the one a device set to
## reduce motion gets. FLOW-07, ARC-34.

## Its times.
@export var config: FadeTransitionConfig


func _leave(tween: Tween) -> void:
	# It may have left already, with the level that ended.
	tween.tween_method(_level_loop.show_hud, _level_loop.hud_presence, 0.0, config.hud_out_time)


func _arrive(tween: Tween) -> void:
	tween.tween_property(snapshot, ^"opacity", 0.0, config.fade_time)
