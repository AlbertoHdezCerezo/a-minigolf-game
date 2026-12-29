class_name LevelSnapshot
extends CanvasLayer
## A picture of the level as it was, over the level as it is: it hides a change, and fades out to
## show what is new. It lies right over the world, under the HUD and the menu, which it never
## holds. Whoever makes the change sets how much of it shows. FLOW-07, FLOW-08, ARC-34.
##
## [codeblock]
## snapshot.cover(hole)
## hole.show_biome(&"moon_harbour")
## create_tween().tween_property(snapshot, ^"opacity", 0.0, 0.35)
## [/codeblock]

## How much of the picture shows, from 0 to 1. At 0 it is dropped.
var opacity: float = 0.0:
	set(value):
		opacity = value
		_picture.modulate.a = value
		if value <= 0.0:
			_drop()

## What holds the picture, while there is one.
var _screen: SubViewport

@onready var _picture: TextureRect = %Picture


## Lays a picture of [param hole] as the screen shows it now over the level. It never leaves the
## graphics card, so it costs one more drawing of the level.
func cover(hole: Hole) -> void:
	_drop()
	_screen = SubViewport.new()
	_screen.size = get_tree().root.size
	_screen.world_3d = get_viewport().find_world_3d()
	_screen.msaa_3d = Viewport.MSAA_4X
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_screen)
	var camera := Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_screen.add_child(camera)
	hole.camera_rig.copy_view_to(camera)
	camera.force_update_transform()
	RenderingServer.force_draw(false)
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_picture.texture = _screen.get_texture()
	_picture.show()
	opacity = 1.0


func _drop() -> void:
	_picture.hide()
	_picture.texture = null
	if _screen:
		_screen.queue_free()
		_screen = null
