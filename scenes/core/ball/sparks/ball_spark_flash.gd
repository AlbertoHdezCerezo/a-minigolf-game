class_name BallSparkFlash
extends MeshInstance3D
## The flash under a burst's drops: a quad on the hit that ball_spark_flash.gdshader draws as a
## disc, flat to the screen, growing and fading with its age. It is made hidden. BALL-07.


func _init(materials: BallSparkMaterials) -> void:
	mesh = materials.quad
	material_override = materials.flash
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## Seconds since the flash was shown: the shader runs its animation from this.
func set_age(age: float) -> void:
	set_instance_shader_parameter(&"age", age)
