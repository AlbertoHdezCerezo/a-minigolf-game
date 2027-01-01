class_name PaperShadow
extends MeshInstance3D
## The shadow a sheet throws on what it lies on. It stands before its sheet in the tree, under
## the same parent, and takes its place, its shape and its bend from it. What hangs over the
## sheet's edge shares its shadow. FRONT-06, ART-01.

const LOOK: PaperLookConfig = preload("res://lib/paper/paper_look.tres")
const _MATERIAL: ShaderMaterial = preload("res://lib/paper/paper_shadow.tres")
## The shadow is drawn this much wider than how far it falls.
const _FALL_ROOM: float = 1.3
## How far under its sheet it lies.
const _UNDER: float = 0.2

## The sheet it is of.
@export var sheet: PaperSheet
## The material it starts from. Without one, the usual.
@export var base_material: ShaderMaterial
## How high the sheet's underside stands over what the shadow falls on.
@export_range(0.0, 100.0, 0.1) var lift: float = 1.0
## How dark it is, as a share of every shadow.
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0
## The sheet that hangs over the edge of [member sheet], if any. A PaperSticker that hangs
## there puts itself here.
@export var hanging: PaperSheet

## How dark it is for now, as a share of its own: a sticker pressed down throws less.
var fade: float = 1.0:
	set(value):
		fade = value
		_apply_strength()

var _material: ShaderMaterial


func _ready() -> void:
	if sheet == null:
		push_error("%s needs a sheet." % get_path())
		return
	position = sheet.position + Vector3.FORWARD * _UNDER
	rotation = sheet.rotation
	var height: float = lift + (sheet.curl.height if sheet.curl else 0.0) + sheet.arch
	var room: float = 2.0 * LOOK.shadow_blur + _FALL_ROOM * height + _hanging_room()
	mesh = PaperMesher.sheet(
		sheet.size + Vector2.ONE * 2.0 * room, sheet.divisions.x, sheet.divisions.y
	)
	_material = (base_material if base_material else _MATERIAL).duplicate()
	material_override = _material
	LOOK.changed.connect(refresh)
	refresh()


## Shows it again, after its sheet or what hangs over it changed. Its room for a bend is that
## of the bend its sheet had when it was ready.
func refresh() -> void:
	_material.set_shader_parameter(&"shadow_color", LOOK.shadow_color)
	_material.set_shader_parameter(&"blur", LOOK.shadow_blur)
	_material.set_shader_parameter(&"sheet_size", sheet.size)
	_material.set_shader_parameter(&"corner_radius", sheet.corner_radius)
	_material.set_shader_parameter(&"lift", lift)
	sheet.apply_bend_to(_material)
	_material.set_shader_parameter(&"has_ground", sheet.ground != null)
	if sheet.ground:
		sheet.ground.apply_as_ground_to(_material, self)
	_apply_hanging()
	_apply_strength()


## Follows the bend of its sheet and of what hangs over it, after one of them moved.
func follow_bend() -> void:
	sheet.apply_bend_to(_material)
	_apply_hanging()


## Sets a value of its material that none of its properties stands for.
func set_parameter(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)


## Hides what of it lies past [param plane] of the stage.
func hide_past(plane: Plane) -> void:
	set_parameter(&"hidden_past", Vector4(plane.normal.x, plane.normal.y, plane.normal.z, plane.d))


func _apply_strength() -> void:
	if _material:
		_material.set_shader_parameter(&"strength", LOOK.shadow_strength * strength * fade)


func _apply_hanging() -> void:
	if hanging == null:
		_material.set_shader_parameter(&"hanging", Vector4.ZERO)
		return
	var place: Transform3D = global_transform.affine_inverse() * hanging.global_transform
	var hanging_scale: float = place.basis.get_scale().x
	var turn: float = place.basis.get_euler().z
	var hanging_size: Vector2 = hanging.size * hanging_scale
	_material.set_shader_parameter(
		&"hanging", Vector4(place.origin.x, place.origin.y, hanging_size.x, hanging_size.y)
	)
	_material.set_shader_parameter(&"hanging_turn", Vector2.from_angle(turn))
	_material.set_shader_parameter(&"hanging_radius", hanging.corner_radius * hanging_scale)
	_material.set_shader_parameter(&"hanging_lift", hanging.thickness * hanging_scale)
	if hanging.curl:
		var bend: Vector4 = hanging.get_shown_curl()
		bend.w *= hanging_scale
		_material.set_shader_parameter(&"hanging_curl", bend)


## The room what hangs over the edge needs: as far as it can stick out.
func _hanging_room() -> float:
	return hanging.size.length() / 2.0 if hanging else 0.0
