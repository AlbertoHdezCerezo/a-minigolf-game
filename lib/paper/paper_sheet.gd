class_name PaperSheet
extends MeshInstance3D
## A sheet of paper, card or sticker in a PaperStage: its shape, what is printed on it, and
## how it bends. A solid one has real thickness. It faces the player, its middle at its origin,
## and stands on its own z. What it is stuck to bends it too. FRONT-06, ARC-31.

const LOOK: PaperLookConfig = preload("res://lib/paper/paper_look.tres")
## The material of a sheet that names none.
const _SHEET_MATERIAL: ShaderMaterial = preload("res://lib/paper/paper_sheet.tres")

@export_group("Shape")
## Its size, in design pixels.
@export var size: Vector2 = Vector2(100.0, 100.0)
## The radius of its corners.
@export_range(0.0, 100.0, 0.5) var corner_radius: float = 0.0
## How thick it is. 0 is a flat sheet, with no sides.
@export_range(0.0, 100.0, 0.1) var thickness: float = 0.0
## How wide the flat cut round its front edge is, when it is solid.
@export_range(0.0, 10.0, 0.1) var cut: float = 1.2
## Whether a solid one has a back, for one that turns over.
@export var has_back: bool = false
## Its columns and rows: more of them bend more smoothly.
@export var divisions: Vector2i = Vector2i.ONE
## The material it starts from: `paper_board.tres` for one that other pieces can go behind or
## pass through. Each sheet has a copy: a picture cannot be a per-instance value.
@export var base_material: ShaderMaterial

@export_group("Look")
## Its colour, and the paper that shows through worn ink.
@export var color: Color = Color.WHITE
## The colour of its sides, when it is solid.
@export var side_color: Color = Color("f1ece2")
## What is printed on it. Without one it is plain.
@export var printed: PaperPrint
## A picture made elsewhere, as a photo, in place of a print. It fills the sheet, and what does
## not fit is left out. The sheet is plain while the picture is empty, and shows it once it is made.
@export var picture: Texture2D:
	set(value):
		if picture:
			picture.changed.disconnect(_show_picture)
		picture = value
		if picture:
			picture.changed.connect(_show_picture)
## How much of the grain it has, 0 to 1.
@export_range(0.0, 1.0, 0.01) var grain: float = 0.0
## Whether what is printed on it is ink, which wears.
@export var is_inked: bool = false
## How dark the hollow under its curl gets.
@export_range(0.0, 1.0, 0.01) var crease: float = 0.0
## How clearly its bend shows in the light.
@export_range(0.0, 2.0, 0.01) var bend_shading: float = 0.0
## How bright the reflections on it are.
@export_range(0.0, 1.0, 0.01) var sheen: float = 0.0

@export_group("Bend")
## The corner that stands off what it lies on. Without one it lies flat.
@export var curl: PaperCurl
## How far its two long sides bow up.
@export_range(0.0, 40.0, 0.5) var arch: float = 0.0
## The sheet it is stuck to, whose bend it follows. It lies flat on it, turned and scaled as
## it likes.
@export var ground: PaperSheet

## How much of its curl it shows: 0 lies flat, 1 stands as high as [member curl] says.
var curl_share: float = 1.0:
	set(value):
		curl_share = value
		if _material:
			_apply_crease()
			apply_bend_to(_material)

var _material: ShaderMaterial


func _ready() -> void:
	mesh = _make_mesh()
	# The shaders bend it out of its box.
	custom_aabb = AABB(
		Vector3(-size.x, -size.y, -size.x), Vector3(2.0 * size.x, 2.0 * size.y, 2.0 * size.x)
	)
	_material = (base_material if base_material else _SHEET_MATERIAL).duplicate()
	material_override = _material
	LOOK.changed.connect(refresh)
	refresh()


## Shows its look and its bend again, after one of them changed. Its shape stays.
func refresh() -> void:
	_material.set_shader_parameter(&"lit_tint", _tint(LOOK.lit_tint))
	_material.set_shader_parameter(&"shade_tint", _tint(LOOK.shade_tint))
	_material.set_shader_parameter(&"hollow_tint", _tint(LOOK.hollow_tint))
	_material.set_shader_parameter(&"grain_texture", LOOK.grain_texture)
	_material.set_shader_parameter(&"grain", grain * LOOK.grain)
	_material.set_shader_parameter(&"ink_wear", LOOK.ink_wear if is_inked else 0.0)
	_material.set_shader_parameter(&"size", size)
	_material.set_shader_parameter(&"corner_radius", corner_radius)
	_material.set_shader_parameter(&"is_solid", thickness > 0.0)
	_material.set_shader_parameter(&"color", color)
	_material.set_shader_parameter(&"side_color", side_color)
	_show_picture()
	_apply_crease()
	_material.set_shader_parameter(&"bend_shading", bend_shading)
	_material.set_shader_parameter(&"sheen", sheen)
	apply_bend_to(_material)
	if ground:
		ground.apply_as_ground_to(_material, self)


## Sets a value of its material that none of its properties stands for.
func set_parameter(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)


## Hides what of it lies past [param plane] of the stage, as behind something it slides out of.
func hide_past(plane: Plane) -> void:
	set_parameter(&"hidden_past", Vector4(plane.normal.x, plane.normal.y, plane.normal.z, plane.d))


## Returns its curl as it shows now, for the shaders. Only for a sheet with a curl.
func get_shown_curl() -> Vector4:
	var shown: Vector4 = curl.to_vector()
	shown.w *= curl_share
	return shown


## Gives [param material] the way this sheet bends, for the sheet and for its shadow.
func apply_bend_to(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"arch", arch)
	if curl:
		material.set_shader_parameter(&"curl", get_shown_curl())


## Gives [param material], of [param thing], this sheet as what the thing lies on.
func apply_as_ground_to(material: ShaderMaterial, thing: Node3D) -> void:
	var place: Transform3D = global_transform.affine_inverse() * thing.global_transform
	var across: Vector3 = place.basis.x
	material.set_shader_parameter(
		&"ground", Vector4(place.origin.x, place.origin.y, across.x, across.y)
	)
	material.set_shader_parameter(&"ground_size", size)
	material.set_shader_parameter(&"ground_arch", arch)
	if curl:
		material.set_shader_parameter(&"ground_curl", get_shown_curl())


## A corner that lies flat has no hollow under it.
func _apply_crease() -> void:
	_material.set_shader_parameter(&"crease", crease * curl_share)


func _make_mesh() -> ArrayMesh:
	if thickness > 0.0:
		return PaperMesher.slab(
			size, corner_radius, thickness, cut, divisions.x, divisions.y, has_back
		)
	return PaperMesher.sheet(size, divisions.x, divisions.y)


## A light can be brighter than white, which a colour uniform would not take.
func _tint(tint: Color) -> Vector3:
	return Vector3(tint.r, tint.g, tint.b)


func _show_picture() -> void:
	if _material == null:
		return
	var shown: Texture2D = printed.get_texture() if printed else null
	var part := Rect2(Vector2.ZERO, Vector2.ONE)
	if shown == null and picture and picture.get_width() > 0:
		shown = picture
		part = PictureFit.filling_part(picture.get_size(), size)
	_material.set_shader_parameter(&"has_picture", shown != null)
	_material.set_shader_parameter(&"picture", shown)
	_material.set_shader_parameter(
		&"picture_part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y)
	)
