class_name DrawnMaterials
extends RefCounted
## What a piece of geometry is drawn with, and so which shaders it makes the renderer compile:
## its override and overlay materials, and for a mesh the material of each surface. PLAT-06.


## Every piece of geometry under `root` that is drawn with a material: shown or hidden, from a
## scene or made in code.
static func geometry_under(root: Node) -> Array[GeometryInstance3D]:
	var drawn: Array[GeometryInstance3D] = []
	# Not only the nodes `root` owns: the ones made in code have no owner.
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		if not of(geometry).is_empty():
			drawn.append(geometry)
	return drawn


## Every material `geometry` is drawn with, each once. A surface with no material is left out,
## and a mesh with no surface yet is drawn with none, whatever its override.
static func of(geometry: GeometryInstance3D) -> Array[Material]:
	var materials: Array[Material] = []
	var mesh_instance: MeshInstance3D = geometry as MeshInstance3D
	if mesh_instance != null and not _has_surfaces(mesh_instance):
		return materials
	_add(materials, geometry.material_overlay)
	if geometry.material_override != null:
		_add(materials, geometry.material_override)
	elif mesh_instance != null:
		for surface: int in mesh_instance.mesh.get_surface_count():
			_add(materials, mesh_instance.get_active_material(surface))
	return materials


## What the renderer compiles to draw `geometry`, each once: the shader of each of its
## materials, or the material itself when it writes its own, as a StandardMaterial3D does.
static func shaders_of(geometry: GeometryInstance3D) -> Array[Resource]:
	var shaders: Array[Resource] = []
	for material: Material in of(geometry):
		var shader_material: ShaderMaterial = material as ShaderMaterial
		var has_shader: bool = shader_material != null and shader_material.shader != null
		var shader: Resource = shader_material.shader if has_shader else material
		if shader not in shaders:
			shaders.append(shader)
	return shaders


static func _has_surfaces(mesh_instance: MeshInstance3D) -> bool:
	return mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() > 0


static func _add(materials: Array[Material], material: Material) -> void:
	if material != null and material not in materials:
		materials.append(material)
