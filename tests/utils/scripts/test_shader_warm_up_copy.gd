extends GdUnitTestSuite
## ShaderWarmUpCopy: a stand-in drawn like the geometry it copies, shown, and with nothing
## else of it. PLAT-06.


func test_a_copy_is_drawn_like_the_original() -> void:
	var original: MeshInstance3D = _mesh_instance()
	original.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var copy: MeshInstance3D = auto_free(ShaderWarmUpCopy.of(original))

	assert_object(copy.mesh).is_same(original.mesh)
	assert_object(copy.material_override).is_same(original.material_override)
	assert_int(copy.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func test_a_copy_keeps_the_instance_shader_parameters() -> void:
	var original: MeshInstance3D = _mesh_instance()
	original.set_instance_shader_parameter(&"age", 2.0)

	var copy: MeshInstance3D = auto_free(ShaderWarmUpCopy.of(original))

	assert_that(copy.get_instance_shader_parameter(&"age")).is_equal(2.0)


func test_a_copy_of_hidden_geometry_is_shown_at_the_origin() -> void:
	var original: MeshInstance3D = _mesh_instance()
	original.hide()
	original.position = Vector3(1.0, 2.0, 3.0)
	original.top_level = true

	var copy: MeshInstance3D = auto_free(ShaderWarmUpCopy.of(original))

	assert_bool(copy.visible).is_true()
	assert_bool(copy.top_level).is_false()
	assert_that(copy.transform).is_equal(Transform3D.IDENTITY)


func test_a_copy_has_no_script_and_no_children() -> void:
	var original: MeshInstance3D = _mesh_instance()
	original.set_script(preload("res://utils/nodes/occlusion_cutout_ring.gd"))
	original.add_child(MeshInstance3D.new())

	var copy: MeshInstance3D = auto_free(ShaderWarmUpCopy.of(original))

	assert_object(copy.get_script()).is_null()
	assert_int(copy.get_child_count()).is_equal(0)


func _mesh_instance() -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = auto_free(MeshInstance3D.new())
	mesh_instance.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type spatial;\ninstance uniform float age = 0.0;\n"
	mesh_instance.material_override = material
	return mesh_instance
