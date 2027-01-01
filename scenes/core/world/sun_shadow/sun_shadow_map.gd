class_name SunShadowMap
extends RefCounted
## What a hole shades in its sun, as an image drawn once: neither moves while it is played.
##
## The hole is seen from straight above, slanted along the rays of the sun, so all that stands
## on one ray lands on one texel, which holds the height of the highest thing on it. A point is
## in the shade when its ray meets something higher. The texels run along the grid of the tiles,
## so the shadow of a wall on a level floor has a clean edge. SunShadow gives the image to the
## shaders, and sun_shadow.gdshaderinc reads it. SCN-05, ARC-10, PLAT-08.

## The side of a texel, in metres, in a hole small enough for it: less than a pixel at the
## closest zoom of a phone.
const TEXEL_SIZE: float = 0.001
## The most texels along a side. A larger hole gets larger texels, and is seen from further away.
const MAX_SIDE: int = 2048
## The sun counts as no lower than this, as the height of a vector of length 1: the shadows of
## a lower one would be endless. The same as in sun_shadow.gdshaderinc.
const LOWEST_SUN: float = 0.05

## Empty texels round the hole, so what is read beside it is in the sun.
const _MARGIN: int = 2
## How far over and under the hole the camera sees, in metres.
const _ROOM: float = 0.05
const _HEIGHTS: StringName = &"heights"
const _SHADER: Shader = preload("res://scenes/core/world/sun_shadow/sun_shadow_height.gdshader")

## The image, or null where nothing is drawn, as in a test with no screen.
var texture: ImageTexture
## How many texels it has along x and z.
var size: Vector2i
## Where it lies on the slanted ground: its corner (x, z) and its size, in metres.
var area: Vector4
## The height of its lowest value and the reach of them all, in metres.
var heights: Vector2


## Draws what [param build], which is in the tree, shades with the sun standing towards
## [param to_sun]. No side of the image gets more than [param max_side] texels.
func _init(build: HoleBuild, to_sun: Vector3, max_side: int = MAX_SIDE) -> void:
	var slant: Vector2 = Vector2(to_sun.x, to_sun.z) / maxf(to_sun.y, LOWEST_SUN)
	var slanted := Transform3D(
		Basis(Vector3.RIGHT, Vector3(-slant.x, 1.0, -slant.y), Vector3.BACK), Vector3.ZERO
	)
	var bounds: AABB = slanted * (build.global_transform * build.playing_bounds)
	var longest: float = maxf(bounds.size.x, bounds.size.z)
	var texel: float = maxf(TEXEL_SIZE, longest / (max_side - 2 * _MARGIN))
	size = Vector2i((Vector2(bounds.size.x, bounds.size.z) / texel).ceil())
	size = (size + Vector2i.ONE * 2 * _MARGIN).mini(max_side)
	area = Vector4(
		bounds.position.x - _MARGIN * texel,
		bounds.position.z - _MARGIN * texel,
		size.x * texel,
		size.y * texel
	)
	heights = Vector2(bounds.position.y - _ROOM, bounds.size.y + 2.0 * _ROOM)
	if DisplayServer.get_name() != "headless":
		texture = ImageTexture.create_from_image(_draw(build, slanted))


## Draws the image in a world of its own and takes it back from the GPU: it is then two bytes a
## texel, where a view kept for it would be eight.
func _draw(build: HoleBuild, slanted: Transform3D) -> Image:
	var material: RID = RenderingServer.material_create()
	RenderingServer.material_set_shader(material, _SHADER.get_rid())
	RenderingServer.material_set_param(material, _HEIGHTS, heights)
	var scenario: RID = RenderingServer.scenario_create()
	var made: Array[RID] = []
	for node: Node in build.find_children("*", "MeshInstance3D", true, false):
		var caster: MeshInstance3D = node
		if caster.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var instance: RID = RenderingServer.instance_create2(caster.mesh.get_rid(), scenario)
		RenderingServer.instance_set_transform(instance, slanted * caster.global_transform)
		RenderingServer.instance_geometry_set_material_override(instance, material)
		made.append(instance)
	var camera: RID = _camera()
	var view: RID = _view(scenario, camera)
	LoneDrawing.draw(build.get_tree().root)
	var image: Image = RenderingServer.texture_2d_get(RenderingServer.viewport_get_texture(view))
	image.convert(Image.FORMAT_RG8)
	made.append_array([view, camera, scenario, material])
	for rid: RID in made:
		RenderingServer.free_rid(rid)
	return image


## A camera that looks straight down on the whole area, with the image's rows along +Z.
func _camera() -> RID:
	const NEAR: float = 0.01
	var camera: RID = RenderingServer.camera_create()
	RenderingServer.camera_set_orthogonal(camera, area.w, NEAR, heights.y + 2.0 * NEAR)
	var place := Vector3(area.x + area.z * 0.5, heights.x + heights.y + NEAR, area.y + area.w * 0.5)
	var down := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	RenderingServer.camera_set_transform(camera, Transform3D(down, place))
	return camera


func _view(scenario: RID, camera: RID) -> RID:
	var view: RID = RenderingServer.viewport_create()
	RenderingServer.viewport_set_size(view, size.x, size.y)
	RenderingServer.viewport_set_scenario(view, scenario)
	RenderingServer.viewport_attach_camera(view, camera)
	RenderingServer.viewport_set_transparent_background(view, true)
	RenderingServer.viewport_set_update_mode(view, RenderingServer.VIEWPORT_UPDATE_ONCE)
	RenderingServer.viewport_set_active(view, true)
	return view
