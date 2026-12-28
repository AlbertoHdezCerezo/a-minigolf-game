class_name PaperPicture
extends TextureRect
## Shows a PaperStage over what lies behind it, filling the screen. It takes no presses: the
## pieces do, where they are. FRONT-06, ARC-31.

## The stage it shows.
@export var stage: PaperStage


func _ready() -> void:
	if stage == null:
		push_error("%s needs a stage." % get_path())
		return
	texture = stage.get_texture()
