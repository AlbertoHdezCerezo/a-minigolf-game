@abstract class_name LoneDrawing
## Draws a picture at once, between two frames of the game, and nothing else of it: drawing the
## screen and every other view again would be most of what the picture costs. PLAT-08.


## Draws the views that wait to be drawn among [param kept] and what is under it, and those that
## are no node. Every other view under [param root] is left as it was last drawn.
static func draw(root: Window, kept: Node = null) -> void:
	var others: Array[RID] = [root.get_viewport_rid()]
	for node: Node in root.find_children("*", "SubViewport", true, false):
		if kept == null or (node != kept and not kept.is_ancestor_of(node)):
			others.append((node as SubViewport).get_viewport_rid())
	for view: RID in others:
		RenderingServer.viewport_set_active(view, false)
	RenderingServer.force_draw(false)
	for view: RID in others:
		RenderingServer.viewport_set_active(view, true)
