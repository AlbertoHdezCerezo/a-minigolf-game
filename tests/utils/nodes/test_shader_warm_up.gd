extends GdUnitTestSuite
## ShaderWarmUp: it draws a copy of everything under a root, hidden things too, one per set
## of shaders, behind a cover, for a few frames, and each shader once in a run. PLAT-06,
## PLAT-08.

const WARM_UP: PackedScene = preload("res://utils/nodes/shader_warm_up.tscn")
## The frames the copies are drawn for, the frame that puts them away and frees them, and one
## more: `process_frame` comes before the nodes process.
const FRAMES_UNTIL_GONE: int = ShaderWarmUp.FRAMES + 3

var _warm_up: ShaderWarmUp
var _root: Node3D


func before_test() -> void:
	_root = auto_free(Node3D.new())
	add_child(_root)
	_warm_up = WARM_UP.instantiate() as ShaderWarmUp
	_root.add_child(_warm_up)


func test_it_draws_a_copy_of_hidden_geometry() -> void:
	var hidden: MeshInstance3D = _add_mesh(_root, _new_material())
	hidden.hide()

	_warm_up.warm_up(_root)

	var copies: Array[Node] = _copies()
	assert_int(copies.size()).is_equal(1)
	var copy: MeshInstance3D = copies[0]
	assert_bool(copy.is_visible_in_tree()).is_true()
	assert_object(copy.mesh).is_same(hidden.mesh)
	assert_object(copy.material_override).is_same(hidden.material_override)


func test_it_draws_a_copy_of_geometry_under_a_hidden_parent() -> void:
	var parent: Node3D = Node3D.new()
	parent.hide()
	_root.add_child(parent)
	_add_mesh(parent, _new_material())

	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(1)
	assert_bool((_copies()[0] as Node3D).is_visible_in_tree()).is_true()


func test_geometry_drawn_with_the_same_shaders_gets_one_copy() -> void:
	var material: ShaderMaterial = _new_material()
	_add_mesh(_root, material)
	_add_mesh(_root, material)

	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(1)


func test_the_same_shader_casting_a_shadow_gets_its_own_copy() -> void:
	var material: ShaderMaterial = _new_material()
	_add_mesh(_root, material)
	var shadowless: MeshInstance3D = _add_mesh(_root, material)
	shadowless.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(2)


func test_geometry_with_no_material_gets_no_copy() -> void:
	_add_mesh(_root, null)

	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(0)
	assert_bool(_cover().visible).is_false()


func test_a_mesh_with_no_surface_yet_is_warmed_once_it_has_one() -> void:
	var late: MeshInstance3D = _add_mesh(_root, _new_material())
	late.mesh = ArrayMesh.new()
	_warm_up.warm_up(_root)

	late.mesh = QuadMesh.new()
	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(1)


func test_the_cover_hides_the_copies_in_the_clear_colour() -> void:
	_add_mesh(_root, _new_material())

	_warm_up.warm_up(_root)

	var cover_color: ColorRect = _warm_up.get_node("%CoverColor")
	assert_bool(_cover().visible).is_true()
	assert_that(cover_color.color).is_equal(RenderingServer.get_default_clear_color())


func test_the_copies_are_in_front_of_the_camera() -> void:
	var camera: Camera3D = Camera3D.new()
	_root.add_child(camera)
	camera.global_position = Vector3(5.0, 3.0, 1.0)
	camera.make_current()
	_add_mesh(_root, _new_material())

	_warm_up.warm_up(_root)

	var copy: Node3D = _copies()[0]
	assert_bool(camera.is_position_in_frustum(copy.global_position)).is_true()


func test_the_copies_and_the_cover_go_after_the_frames() -> void:
	_add_mesh(_root, _new_material())
	_warm_up.warm_up(_root)

	await _frames(FRAMES_UNTIL_GONE)

	assert_int(_copies().size()).is_equal(0)
	assert_bool(_cover().visible).is_false()


func test_the_copies_stay_while_the_frames_are_drawn() -> void:
	_add_mesh(_root, _new_material())
	_warm_up.warm_up(_root)

	await _frames(ShaderWarmUp.FRAMES)

	assert_int(_copies().size()).is_equal(1)
	assert_bool(_cover().visible).is_true()


func test_what_was_drawn_once_is_not_drawn_again() -> void:
	_add_mesh(_root, _new_material())
	_warm_up.warm_up(_root)
	await _frames(FRAMES_UNTIL_GONE)

	_warm_up.warm_up(_root)

	assert_int(_copies().size()).is_equal(0)
	assert_bool(_cover().visible).is_false()


func _add_mesh(parent: Node, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = QuadMesh.new()
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


## A material with a shader no other test has: a shader is warmed once in a run.
func _new_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type spatial;\n"
	return material


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _copies() -> Array[Node]:
	return _warm_up.get_node("%Copies").get_children()


func _cover() -> CanvasLayer:
	return _warm_up.get_node("%Cover")
