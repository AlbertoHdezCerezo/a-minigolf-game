@tool
@abstract class_name LevelEnvironmentPart
extends Node3D
## One feature of a level's environment. Picks its settings from the LevelEnvironmentConfig,
## applies them, and applies them again when they change. Left out when the environment has
## none, and while the part is out of the tree: what it gives the shaders is global and would
## outlive it. ARC-10.

var _settings: EditableConfig


## The way a direction points, flat on the ground: 0° is +Z, 90° is +X.
static func flat_direction(degrees: float) -> Vector3:
	var angle: float = deg_to_rad(degrees)
	return Vector3(sin(angle), 0.0, cos(angle))


## _ready() runs once: a part put back in the tree shows its settings again here.
func _enter_tree() -> void:
	_show()


func _ready() -> void:
	_show()


func _exit_tree() -> void:
	_leave_out()


## Takes this part's settings from [param environment] and shows them. A null environment, or
## one without these settings, leaves the part out.
func apply(environment: LevelEnvironmentConfig) -> void:
	if _settings:
		_settings.changed.disconnect(_show)
	_settings = _pick(environment) if environment else null
	visible = _settings != null
	if _settings:
		_settings.changed.connect(_show)
		_show()
	else:
		_leave_out()


## Does nothing until the part is ready and in the tree: its settings can change before, or
## after it has left.
func _show() -> void:
	if _settings == null or not is_node_ready() or not is_inside_tree():
		return
	_refresh()


@abstract func _pick(environment: LevelEnvironmentConfig) -> EditableConfig

## Shows the settings. Only called with settings, ready and in the tree.
@abstract func _refresh() -> void

## Undoes what hiding the node does not undo by itself.
@abstract func _leave_out() -> void
