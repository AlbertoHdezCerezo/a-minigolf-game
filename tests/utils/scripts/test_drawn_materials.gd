extends GdUnitTestSuite
## DrawnMaterials: the geometry under a node that is drawn with a material, the materials a
## piece of geometry is drawn with, each once, and what the renderer compiles for them.
## PLAT-06.


func test_an_override_material_is_what_a_mesh_is_drawn_with() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	mesh_instance.mesh.surface_set_material(0, StandardMaterial3D.new())
	var override := ShaderMaterial.new()
	mesh_instance.material_override = override

	var materials: Array[Material] = DrawnMaterials.of(mesh_instance)

	assert_array(materials).contains_exactly([override])


func test_a_mesh_without_an_override_is_drawn_with_its_surface_materials() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	var surface := StandardMaterial3D.new()
	mesh_instance.mesh.surface_set_material(0, surface)

	var materials: Array[Material] = DrawnMaterials.of(mesh_instance)

	assert_array(materials).contains_exactly([surface])


func test_a_surface_override_replaces_the_surface_material() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	mesh_instance.mesh.surface_set_material(0, StandardMaterial3D.new())
	var surface_override := ShaderMaterial.new()
	mesh_instance.set_surface_override_material(0, surface_override)

	var materials: Array[Material] = DrawnMaterials.of(mesh_instance)

	assert_array(materials).contains_exactly([surface_override])


func test_an_overlay_is_drawn_as_well() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	var override := ShaderMaterial.new()
	var overlay := ShaderMaterial.new()
	mesh_instance.material_override = override
	mesh_instance.material_overlay = overlay

	var materials: Array[Material] = DrawnMaterials.of(mesh_instance)

	assert_array(materials).contains_exactly_in_any_order([override, overlay])


func test_a_mesh_with_no_material_is_drawn_with_none() -> void:
	assert_array(DrawnMaterials.of(_mesh_instance())).is_empty()


func test_a_mesh_with_no_surface_is_drawn_with_none_whatever_its_override() -> void:
	var no_mesh: MeshInstance3D = auto_free(MeshInstance3D.new())
	no_mesh.material_override = ShaderMaterial.new()
	var no_surface: MeshInstance3D = auto_free(MeshInstance3D.new())
	no_surface.mesh = ArrayMesh.new()
	no_surface.material_override = ShaderMaterial.new()

	assert_array(DrawnMaterials.of(no_mesh)).is_empty()
	assert_array(DrawnMaterials.of(no_surface)).is_empty()


func test_a_shader_material_compiles_its_shader() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	mesh_instance.material_override = material

	assert_array(DrawnMaterials.shaders_of(mesh_instance)).contains_exactly([material.shader])


func test_a_material_without_a_shader_of_its_own_compiles_itself() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	var material := StandardMaterial3D.new()
	mesh_instance.material_override = material

	assert_array(DrawnMaterials.shaders_of(mesh_instance)).contains_exactly([material])


func test_two_materials_with_one_shader_compile_it_once() -> void:
	var mesh_instance: MeshInstance3D = _mesh_instance()
	var shader := Shader.new()
	var override := ShaderMaterial.new()
	override.shader = shader
	var overlay := ShaderMaterial.new()
	overlay.shader = shader
	mesh_instance.material_override = override
	mesh_instance.material_overlay = overlay

	assert_array(DrawnMaterials.shaders_of(mesh_instance)).contains_exactly([shader])


func test_the_geometry_under_a_node_is_found_shown_or_hidden_at_any_depth() -> void:
	var root: Node3D = auto_free(Node3D.new())
	var shown: MeshInstance3D = _mesh_instance_with_a_material()
	var hidden: MeshInstance3D = _mesh_instance_with_a_material()
	hidden.hide()
	var group := Node3D.new()
	root.add_child(shown)
	root.add_child(group)
	group.add_child(hidden)

	var found: Array[GeometryInstance3D] = DrawnMaterials.geometry_under(root)

	assert_array(found).contains_exactly_in_any_order([shown, hidden])


func test_geometry_drawn_with_no_material_and_other_nodes_are_left_out() -> void:
	var root: Node3D = auto_free(Node3D.new())
	root.add_child(_mesh_instance())
	root.add_child(Node3D.new())

	assert_array(DrawnMaterials.geometry_under(root)).is_empty()


func _mesh_instance_with_a_material() -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = QuadMesh.new()
	mesh_instance.material_override = ShaderMaterial.new()
	return mesh_instance


func _mesh_instance() -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = auto_free(MeshInstance3D.new())
	mesh_instance.mesh = QuadMesh.new()
	return mesh_instance
