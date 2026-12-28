class_name PaperPrint
extends SubViewport
## What is printed on a sheet: its children, Controls laid out in design pixels, drawn once
## into a picture. It is drawn again when the language changes or the window changes size, so
## the words are always as sharp as the screen. FRONT-06, PLAT-07.

## It is drawn this much finer than the screen shows it, so it stays sharp as the paper leans.
const _FINER: float = 1.5

## The size of the picture, in design pixels.
@export var design_size: Vector2i = Vector2i(100, 100)


func _ready() -> void:
	disable_3d = true
	transparent_bg = true
	size_2d_override = design_size
	size_2d_override_stretch = true
	get_tree().root.size_changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Draws it again, after what is on it changed.
func refresh() -> void:
	var sharpness: float = PaperStage.pixels_per_unit(get_tree().root) * _FINER
	size = Vector2i((Vector2(design_size) * sharpness).ceil())
	render_target_update_mode = SubViewport.UPDATE_ONCE
