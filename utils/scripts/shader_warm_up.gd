class_name ShaderWarmUp
extends RefCounted
## Gets the shaders of a scene compiled before the player needs them. The Compatibility renderer
## compiles a shader the first time something with it is drawn, which stops the game for a moment,
## so everything is drawn once, hidden or not, in a frame that never reaches the screen. No node
## changes. ARC-35.

## The size of the patch each material of the 2D scene is drawn on, in pixels.
const _PATCH: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)


## Draws everything under [param root] once, out of sight. Its nodes have been in the tree for a
## frame.
static func draw_all_in(root: Node) -> void:
	var pieces: Array[GeometryInstance3D] = _find_pieces(root)
	for piece: GeometryInstance3D in pieces:
		_force(piece.get_instance(), true, true)
	var patches: Array[RID] = _add_patches(root)
	RenderingServer.force_draw(false)
	for piece: GeometryInstance3D in pieces:
		_force(piece.get_instance(), piece.is_visible_in_tree(), false)
	for patch: RID in patches:
		RenderingServer.free_rid(patch)


## Shows an instance or not, and draws it even out of sight of the camera, or not.
static func _force(instance: RID, is_shown: bool, is_everywhere: bool) -> void:
	RenderingServer.instance_set_visible(instance, is_shown)
	RenderingServer.instance_set_ignore_culling(instance, is_everywhere)


static func _find_pieces(root: Node) -> Array[GeometryInstance3D]:
	var pieces: Array[GeometryInstance3D] = []
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		pieces.append(node as GeometryInstance3D)
	return pieces


## A hidden control has nothing to draw yet, so a patch with its material is drawn in its place.
static func _add_patches(root: Node) -> Array[RID]:
	var patches: Array[RID] = []
	var seen: Dictionary[Shader, bool] = {}
	for node: Node in root.find_children("*", "CanvasItem", true, false):
		var item := node as CanvasItem
		var material := item.material as ShaderMaterial
		if material == null or seen.has(material.shader):
			continue
		seen[material.shader] = true
		var patch: RID = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(patch, root.get_viewport().world_2d.canvas)
		RenderingServer.canvas_item_set_material(patch, material.get_rid())
		RenderingServer.canvas_item_add_rect(patch, _PATCH, Color.WHITE)
		patches.append(patch)
	return patches
