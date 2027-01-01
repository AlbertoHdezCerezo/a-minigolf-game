class_name PaperPrint
extends SubViewport
## What is printed on a sheet: its children, Controls laid out in design pixels, drawn once
## into a picture. It is drawn again when the language changes or the window changes size, so
## the words are always as sharp as the screen. While its PaperStage is out of sight, or the cover
## of its notebook is closed over it, it has no picture, and it is drawn as it then is when it can
## be seen again. FRONT-06, ARC-31, PLAT-07.

## It is drawn this much finer than the screen shows it, so it stays sharp as the paper leans.
const _FINER: float = 1.25

## The size of the picture, in design pixels.
@export var design_size: Vector2i = Vector2i(100, 100)

## Whether it is out of sight: it then gives back the memory of its picture, and waits to be drawn.
## Its PaperStage says so.
var is_away: bool = false:
	set(value):
		if value == is_away:
			return
		is_away = value
		if is_node_ready():
			refresh()

## Whether a closed cover lies over it: it waits just the same. Its PaperNotebook says so.
var is_covered: bool = false:
	set(value):
		if value == is_covered:
			return
		is_covered = value
		if is_node_ready():
			refresh()


func _ready() -> void:
	disable_3d = true
	transparent_bg = true
	size_2d_override = design_size
	size_2d_override_stretch = true
	get_tree().root.size_changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		# Not in _enter_tree(), which a print of its own kind may have too.
		var stage := get_parent().get_viewport() as PaperStage
		is_away = stage != null and stage.is_away
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Draws it again, after what is on it changed. Out of sight it waits until it is seen.
func refresh() -> void:
	var sharpness: float = PaperStage.pixels_per_unit(get_tree().root) * _FINER
	# Its size first: at the smallest one, its letters would be made tiny, and then all again.
	size = Vector2i((Vector2(design_size) * sharpness).ceil())
	oversampling_override = 0.0
	if not (is_away or is_covered):
		render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	# Its letters stay made for the size it comes back to: to make them all then takes longer than a
	# frame.
	oversampling_override = get_oversampling()
	size = PaperStage.SMALLEST
	render_target_update_mode = SubViewport.UPDATE_DISABLED
