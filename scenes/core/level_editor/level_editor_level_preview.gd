class_name LevelEditorLevelPreview
extends Control
## The picture of a level on its card, in a box with round corners: the level itself under
## its sky, as LevelEditorLevelPictures drew it. Until that picture is made the card shows
## the sky of the level's biome alone.

const SHADER: Shader = preload("res://scenes/core/level_editor/level_editor_level_preview.gdshader")
const CORNER_RADIUS: float = 11.0

## The picture of the level, or null while it is not made.
var picture: Texture2D:
	set(value):
		picture = value
		_box.set_shader_parameter(&"picture_share", 1.0 if picture != null else 0.0)
		queue_redraw()

## Paints the sky, or the picture when there is one, and cuts the corners round.
var _box: ShaderMaterial = ShaderMaterial.new()
var _has_sky: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	# The picture is drawn larger than it is shown.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_box.shader = SHADER
	_box.set_shader_parameter(&"corner_radius", CORNER_RADIUS)
	_box.set_shader_parameter(&"picture_share", 0.0)
	material = _box


## Paints the sky of [param biome] until the picture is made.
func show_sky(biome: BiomeConfig) -> void:
	_has_sky = biome != null and biome.sky != null
	if _has_sky:
		_box.set_shader_parameter(&"bottom_color", biome.sky.bottom_color)
		_box.set_shader_parameter(&"center_color", biome.sky.center_color)
		_box.set_shader_parameter(&"top_color", biome.sky.top_color)
	queue_redraw()


func _draw() -> void:
	# The corners are cut for the size the card has now.
	_box.set_shader_parameter(&"size", size)
	if picture != null:
		draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false)
	elif _has_sky:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
