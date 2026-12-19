class_name BallSpark
extends MeshInstance3D
## One drop of a burst: a quad on the hit that ball_spark.gdshader draws flat to the screen and
## animates from its age. It is made hidden, and shown with the layout of the drop it is to be.
## BALL-07.


func _init(materials: BallSparkMaterials) -> void:
	mesh = materials.quad
	material_override = materials.spark
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## Shows the drop at the start of its flight, laid out as given, off a wall facing hit_normal.
func show_as(layout: BallSparkLayout, hit_normal: Vector3) -> void:
	set_instance_shader_parameter(&"hit_normal", hit_normal)
	set_instance_shader_parameter(&"burst_strength", layout.burst_strength)
	set_instance_shader_parameter(&"fan_angle", layout.fan_angle)
	set_instance_shader_parameter(&"length_m", layout.length)
	set_instance_shader_parameter(&"start_offset", layout.start_offset)
	set_instance_shader_parameter(&"travel", layout.travel)
	set_instance_shader_parameter(&"curve", layout.curve)
	set_age(0.0)
	show()


## Seconds since the drop was shown: the shader runs its animation from this.
func set_age(age: float) -> void:
	set_instance_shader_parameter(&"age", age)
