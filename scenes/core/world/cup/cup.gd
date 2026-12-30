class_name Cup
extends Node3D
## The cup the ball drops into, with its flag. The hole cuts a pocket of this radius and depth
## into the green under it, so a slow ball loses its support and falls in while a fast one
## crosses and catches the far rim. A sensor in the lower half of the pocket says when the ball
## falls in and when it leaves. A liner lines that same lower half: it is made of the cup's own
## material, so the ball's drop, knocks and roll down there sound like a cup. BALL-05, BALL-06,
## ARC-05, ARC-09.

## The ball fell into the cup.
signal ball_entered(ball: Ball)
## The ball left the cup: it bounced out, or was put somewhere else.
signal ball_left(ball: Ball)

## How much of the pocket's depth the sensor and the liner fill, from the bottom up: a ball
## that only dips over the rim reaches neither, so it lips out as if they were not there.
const LOWER_SHARE: float = 0.5
## How far inside the pocket the liner stands, at the sides and above the bottom: further than
## the physics engine looks ahead for contacts, so a ball on the liner never touches the floor
## behind it.
const LINER_INSET: float = 0.003
## The sides of the liner's round wall.
const LINER_SEGMENTS: int = 32

## The cup's radius; the hole builder cuts the pocket to match.
@export_range(0.01, 0.2, 0.001, "suffix:m") var radius: float = 0.036
## How deep the pocket goes below the green.
@export_range(0.01, 0.3, 0.001, "suffix:m") var depth: float = 0.06

@onready var _sensor: Area3D = %Sensor
@onready var _sensor_shape: CollisionShape3D = %SensorShape
@onready var _liner_shape: CollisionShape3D = %LinerShape


func _ready() -> void:
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = depth * LOWER_SHARE
	_sensor_shape.shape = cylinder
	_sensor_shape.position = Vector3.DOWN * (depth - cylinder.height * 0.5)
	_liner_shape.shape = _make_liner()
	_sensor.body_entered.connect(_on_sensor_body_entered)
	_sensor.body_exited.connect(_on_sensor_body_exited)


## Whether `point` is inside the cup: within its rim, below the green and above its bottom.
## This is the pocket's shape, for the hole builder and its checks. Whether the ball has fallen
## in is the sensor's word: `ball_entered` and `ball_left`.
func holds(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	var is_inside_rim: bool = Vector2(local.x, local.z).length() < radius
	return is_inside_rim and local.y < 0.0 and local.y > -depth


## The liner: a round wall as high as the sensor and a bottom, a little smaller than the pocket.
func _make_liner() -> ConcavePolygonShape3D:
	var faces: PackedVector3Array = PackedVector3Array()
	var top: Vector3 = Vector3.DOWN * depth * (1.0 - LOWER_SHARE)
	var bottom: Vector3 = Vector3.DOWN * (depth - LINER_INSET)
	for segment: int in LINER_SEGMENTS:
		var from: Vector3 = _on_liner_wall(segment)
		var to: Vector3 = _on_liner_wall(segment + 1)
		faces.append_array([from + top, to + top, to + bottom])
		faces.append_array([from + top, to + bottom, from + bottom])
		faces.append_array([bottom, from + bottom, to + bottom])
	var liner: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	liner.backface_collision = true
	liner.set_faces(faces)
	return liner


## The point of the liner's wall at the start of `segment`, at the height of the green.
func _on_liner_wall(segment: int) -> Vector3:
	var angle: float = TAU * segment / LINER_SEGMENTS
	return Vector3(cos(angle), 0.0, sin(angle)) * (radius - LINER_INSET)


func _on_sensor_body_entered(body: Node3D) -> void:
	var ball: Ball = body as Ball
	if ball != null:
		ball_entered.emit(ball)


func _on_sensor_body_exited(body: Node3D) -> void:
	var ball: Ball = body as Ball
	if ball != null:
		ball_left.emit(ball)
