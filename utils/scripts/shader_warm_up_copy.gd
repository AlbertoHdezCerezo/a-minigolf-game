class_name ShaderWarmUpCopy
extends RefCounted
## A stand-in for a piece of geometry, for a ShaderWarmUp to draw in its place: the same mesh,
## materials, shadow setting and instance shader parameters, so drawing it compiles the same
## shaders, and nothing else of the original. PLAT-06.


## A copy of `geometry` that only has to be drawn: shown, at the origin of whatever it is
## added to, with no script, signals, groups or children.
static func of(geometry: GeometryInstance3D) -> GeometryInstance3D:
	# Flags of 0: no script, signals or groups.
	var copy: GeometryInstance3D = geometry.duplicate(0) as GeometryInstance3D
	for child: Node in copy.get_children():
		copy.remove_child(child)
		child.queue_free()
	copy.transform = Transform3D.IDENTITY
	copy.top_level = false
	copy.show()
	return copy
