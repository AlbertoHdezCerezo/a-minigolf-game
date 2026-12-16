@tool
class_name CourseBaker
extends Node3D
## Root of a course built by hand with CSG shapes. Bake turns it into the course scene the game
## loads: one mesh and one collision shape per surface type, so a surface has no seams for the
## ball to catch on, with the tee and the cup where the layout puts them and the cup's pocket
## cut into the floor. Editor only. ARC-05, LVL-04, SCN-03, FLOW-01, BALL-05.

## A face whose normal points up at least this much is a playing surface: floors and ramps,
## not the sides of the blocks or their undersides.
const MIN_UPWARD_NORMAL: float = 0.5
const FLOOR_MATERIAL: Material = preload("res://scenes/core/course/floor.tres")
const WALLS_MATERIAL: Material = preload("res://scenes/core/course/walls.tres")
## Walls are livelier and smoother than the floor; CSG collision cannot carry this.
const WALLS_PHYSICS: PhysicsMaterial = preload("res://scenes/core/course/walls_physics.tres")
const TEE_SCENE: PackedScene = preload("res://scenes/core/tee/tee.tscn")
const CUP_SCENE: PackedScene = preload("res://scenes/core/cup/cup.tscn")
## The pocket's cutter starts this far above the green, so the cut leaves no skin on top.
const CUP_HOLE_OVERSHOOT: float = 0.01

## Where the level's pieces go.
@export var layout: LevelLayoutData

## Where the baked course is saved.
@export_file("*.tscn") var baked_path: String
## How far below the lowest playing surface the ball counts as lost (FLOW-04).
@export_range(0.0, 5.0, 0.01, "suffix:m") var out_of_bounds_margin: float = 0.25
@export_tool_button("Bake", "Bake") var bake_action: Callable = bake

@onready var _floor: CSGCombiner3D = %Floor
@onready var _walls: CSGCombiner3D = %Walls
@onready var _cup_hole: CSGCylinder3D = get_node_or_null(^"%CupHole")


## Bakes the course and saves it to `baked_path`. Returns the error from saving, or an error
## without saving when the floor or the walls have nothing to bake. It takes a frame: the CSG
## shapes only rebuild between frames, after the cup's pocket has moved.
func bake() -> Error:
	if baked_path.is_empty():
		push_error("CourseBaker: set baked_path before baking.")
		return ERR_FILE_BAD_PATH
	if layout == null:
		push_error("CourseBaker: set layout before baking.")
		return ERR_UNCONFIGURED
	if not is_inside_tree() or _cup_hole == null:
		push_error("CourseBaker: bake from inside a scene tree, with a CupHole in the Floor.")
		return ERR_UNCONFIGURED
	# Kept as an instance of its scene, so the bake stores only where it stands.
	var cup: Cup = CUP_SCENE.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	cup.position = layout.cup_position
	_place_cup_hole(cup)
	await get_tree().process_frame
	var course := Course.new()
	course.name = name.trim_suffix("Csg")
	var floor_mesh: ArrayMesh = _add_surface(
		course, &"Floor", _floor, FLOOR_MATERIAL, Course.GROUND_LAYER, null
	)
	var walls_mesh: ArrayMesh = _add_surface(
		course, &"Walls", _walls, WALLS_MATERIAL, Course.WALLS_LAYER, WALLS_PHYSICS
	)
	if floor_mesh == null or walls_mesh == null:
		course.queue_free()
		cup.queue_free()
		return ERR_CANT_CREATE
	var tee: Tee = TEE_SCENE.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	tee.position = layout.tee_position
	_adopt(course, course, tee)
	course.tee = tee
	_adopt(course, course, cup)
	course.cup = cup
	# The walls' tops, not their feet sunk into the floor.
	course.playing_bounds = _upward_bounds(floor_mesh).merge(_upward_bounds(walls_mesh))
	course.out_of_bounds_height = course.playing_bounds.position.y - out_of_bounds_margin
	var scene := PackedScene.new()
	var error: Error = scene.pack(course)
	if error == OK:
		error = ResourceSaver.save(scene, baked_path)
	course.queue_free()
	if error == OK and Engine.is_editor_hint():
		_reload_in_editor()
	return error


## Refreshes the baked scene's tab, if it is open: a tab still showing the old bake would
## overwrite the new one when saved. The editor's interface is reached by name, because
## exported builds don't have it.
func _reload_in_editor() -> void:
	var editor: Object = Engine.get_singleton(&"EditorInterface")
	var open_scenes: PackedStringArray = editor.call(&"get_open_scenes")
	if open_scenes.has(baked_path):
		editor.call(&"reload_scene_from_path", baked_path)


## Moves the cutter of the cup's pocket under the cup and sizes it to match.
func _place_cup_hole(cup: Cup) -> void:
	_cup_hole.radius = cup.radius
	_cup_hole.height = cup.depth + CUP_HOLE_OVERSHOOT
	_cup_hole.position = cup.position + Vector3.UP * (CUP_HOLE_OVERSHOOT - _cup_hole.height * 0.5)


## Adds a mesh and a static body with one collision shape for `source` to `course`. Returns
## the mesh, or null when `source` has nothing to bake.
func _add_surface(
	course: Course,
	surface_name: StringName,
	source: CSGShape3D,
	default_material: Material,
	layer: int,
	physics: PhysicsMaterial,
) -> ArrayMesh:
	var mesh: ArrayMesh = source.bake_static_mesh()
	var shape: ConcavePolygonShape3D = source.bake_collision_shape()
	# An empty combiner bakes an empty mesh and shape, not null.
	if mesh == null or shape == null or shape.get_faces().is_empty():
		push_error("CourseBaker: %s has no shapes to bake." % source.name)
		return null
	for index: int in mesh.get_surface_count():
		if mesh.surface_get_material(index) == null:
			mesh.surface_set_material(index, default_material)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = surface_name
	mesh_instance.mesh = mesh
	_adopt(course, course, mesh_instance)

	var body := StaticBody3D.new()
	body.name = &"Body"
	body.collision_layer = layer
	body.collision_mask = 0
	body.physics_material_override = physics
	_adopt(course, mesh_instance, body)

	# Thin triangles seen from behind must still stop the ball (found in #21).
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.name = &"Shape"
	collision.shape = shape
	_adopt(course, body, collision)
	return mesh


## The box round every vertex of `mesh` whose face points up: floors and ramps, not the sides
## of the blocks or their undersides. The baked mesh is flat-shaded, so a vertex's normal is its
## face's.
func _upward_bounds(mesh: ArrayMesh) -> AABB:
	var bounds := AABB()
	var is_empty: bool = true
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in vertices.size():
			if normals[index].y < MIN_UPWARD_NORMAL:
				continue
			if is_empty:
				bounds = AABB(vertices[index], Vector3.ZERO)
				is_empty = false
			else:
				bounds = bounds.expand(vertices[index])
	return bounds


## Adds `child` under `parent` so that it is saved with `course`.
func _adopt(course: Course, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = course
