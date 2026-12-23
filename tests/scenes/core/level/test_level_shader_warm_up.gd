extends GdUnitTestSuite
## The level warms what is in it when it opens, and every shader of the game is in it by
## then, on geometry its ShaderWarmUp copies: a shader put on something only later would be
## compiled mid-play, and stop the game for a frame. PLAT-06, PLAT-08, ARC-10.

const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
## Where the game's shaders are. scenes/debug/ is not in release builds.
const SHADER_FOLDERS: Array[String] = ["res://scenes/core", "res://utils"]


func test_the_level_warms_what_is_in_it_when_it_opens() -> void:
	var level: Level = auto_free(LEVEL_SCENE.instantiate() as Level)
	# Something no other test has warmed: a shader is warmed once in a run.
	var hidden := MeshInstance3D.new()
	hidden.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type spatial;\n"
	hidden.material_override = material
	hidden.hide()
	level.add_child(hidden)

	add_child(level)

	var copies: Array[Node] = level.get_node("%ShaderWarmUp/%Copies").get_children()
	var copied: Array[Material] = []
	for copy: MeshInstance3D in copies:
		copied.append(copy.material_override)
	assert_array(copied).contains([material])


func test_every_spatial_shader_is_on_geometry_in_the_level() -> void:
	var level: Level = auto_free(LEVEL_SCENE.instantiate() as Level)
	add_child(level)
	var in_the_level: Array[String] = _shader_paths_under(level)

	var shaders: Array[String] = []
	for folder: String in SHADER_FOLDERS:
		shaders.append_array(_spatial_shaders_in(folder))

	assert_array(shaders).is_not_empty()
	for path: String in shaders:
		(
			assert_bool(path in in_the_level)
			. override_failure_message(
				"%s is on no geometry in the level: ShaderWarmUp cannot warm it" % path
			)
			. is_true()
		)


func _shader_paths_under(node: Node) -> Array[String]:
	var paths: Array[String] = []
	for geometry: GeometryInstance3D in DrawnMaterials.geometry_under(node):
		for shader: Resource in DrawnMaterials.shaders_of(geometry):
			paths.append(shader.resource_path)
	return paths


func _spatial_shaders_in(folder: String) -> Array[String]:
	var paths: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		paths.append_array(_spatial_shaders_in(folder.path_join(directory)))
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if file.get_extension() != "gdshader":
			continue
		var shader: Shader = load(path)
		if shader.get_mode() == Shader.MODE_SPATIAL:
			paths.append(path)
	return paths
