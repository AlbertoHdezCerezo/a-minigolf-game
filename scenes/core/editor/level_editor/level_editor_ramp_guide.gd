class_name LevelEditorRampGuide
extends Control
## The outline of the ramp that a press would remove, over the level. It lies flat on the
## screen, for a ramp is found through what stands in front of it, in the danger ink of the HUD
## it is in. EDIT-09.

const REMOVED_FILL: float = 0.12
const REMOVED_LINE: float = 2.0
const REMOVED_DASH: float = 5.0

## The tool it shows.
var tool: LevelEditorRampTool:
	set(value):
		tool = value
		tool.changed.connect(queue_redraw)
## The sizes of the grid the level stands on.
var grid: CourseGridData


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Returns where [param points] of the world show, to draw them there.
func on_screen(points: PackedVector3Array) -> PackedVector2Array:
	var camera: Camera3D = get_viewport().get_camera_3d()
	# The HUD starts under the tabs, not in the corner of the screen.
	var from_screen: Transform2D = get_global_transform().affine_inverse()
	var shown := PackedVector2Array()
	for point: Vector3 in points:
		shown.append(from_screen * ScreenProjection.world_to_screen(camera, point))
	return shown


func _draw() -> void:
	if tool == null or tool.tab == null:
		return
	if tool.ramp_to_remove >= 0:
		_draw_removed(tool.tab.hole.ramps[tool.ramp_to_remove])


func _draw_removed(ramp: HoleRamp) -> void:
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_DANGER)
	var shape := HoleRampShape.new(ramp, grid)
	var outline: PackedVector2Array = on_screen(shape.lefts)
	var back: PackedVector2Array = on_screen(shape.rights)
	back.reverse()
	outline.append_array(back)
	# The outline of a ramp bent tight crosses itself: it has no inside to fill.
	if not Geometry2D.triangulate_polygon(outline).is_empty():
		draw_colored_polygon(outline, Color(ink, REMOVED_FILL))
	for index: int in outline.size():
		draw_dashed_line(outline[index - 1], outline[index], ink, REMOVED_LINE, REMOVED_DASH)
