class_name NotebookPen
extends MeshInstance3D
## The pen lying loose in the wire of a notebook: it slides to the lower end, dips and rolls as
## the notebook leans or is pulled. FRONT-06.

var config: NotebookConfig
var data: PenData

var _slide: Spring
var _dip: Spring
var _roll: Spring


func _ready() -> void:
	mesh = NotebookMesher.pen(data)
	_slide = _loose()
	_dip = _loose()
	_roll = _loose()
	_place()


## Follows the notebook for [param delta] seconds: how it is turned and leans, in degrees, how
## fast it swings, and how fast it moves down the screen.
func follow(delta: float, turn: float, lean: Vector2, swing_speed: float, speed: float) -> void:
	_slide.target = _within(
		lean.y * config.pen_slide_by_lean - turn * config.pen_slide, config.pen_slide_most
	)
	_dip.target = _within(
		lean.y * config.pen_dip + swing_speed * config.pen_dip_by_swing, config.pen_dip_most
	)
	_roll.target = (
		lean.x * config.pen_roll
		+ _slide.value * config.pen_roll_by_slide
		+ speed * config.pen_roll_by_speed
	)
	_slide.step(delta)
	_dip.step(delta)
	_roll.step(delta)
	_place()


func _place() -> void:
	position = Vector3(
		data.place + _within(_slide.value, config.pen_slide_most),
		config.pen_place.x,
		config.pen_place.y
	)
	var dip: float = deg_to_rad(_within(_dip.value, config.pen_dip_most))
	basis = Basis(Vector3.BACK, dip) * Basis(Vector3.RIGHT, deg_to_rad(_roll.value))


func _loose() -> Spring:
	return Spring.new(0.0, config.pen_rate, config.pen_damping)


func _within(value: float, most: float) -> float:
	return clampf(value, -most, most)
