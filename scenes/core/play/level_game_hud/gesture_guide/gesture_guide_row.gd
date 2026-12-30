class_name GestureGuideRow
extends HBoxContainer
## One gesture of the gesture guide: a moving picture of a hand making it, then a line of
## text, both in the ink of the theme the row is drawn with. The picture is one quad whose
## shader draws the gesture at a phase of its loop; the GestureGuide moves the phase.
## HUD-03, ARC-19.

const PHASE: StringName = &"phase"

## The shader that draws the gesture's picture.
@export var icon: Shader
## The key of the text that says what the gesture is, in a few words.
@export var text: String
## Where in its loop the picture stands when it does not move.
@export_range(0.0, 1.0, 0.01) var still_phase: float = 0.5

@onready var _picture: ColorRect = %Picture
@onready var _text: Label = %Text
@onready var _drawing: ShaderMaterial = _picture.material


func _ready() -> void:
	_drawing.shader = icon
	_text.text = text
	_show_ink()
	show_still()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_show_ink()


## Shows the picture at [param phase] of its loop: 0 at its start, 1 at its end.
func show_phase(phase: float) -> void:
	_drawing.set_shader_parameter(PHASE, phase)


## Shows the picture standing still, mid-gesture.
func show_still() -> void:
	show_phase(still_phase)


## Draws the picture in the ink the text is written in.
func _show_ink() -> void:
	_picture.color = get_theme_color(UiThemeConfig.FONT_COLOR, UiThemeConfig.LABEL)
