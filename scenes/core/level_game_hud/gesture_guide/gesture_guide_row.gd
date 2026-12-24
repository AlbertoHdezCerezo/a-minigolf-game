class_name GestureGuideRow
extends VBoxContainer
## One gesture of the gesture guide: a moving picture of a hand making it, then a line of
## text, under a thin line that sets it apart from the row above. The picture is one quad
## whose shader draws the gesture at a phase of its loop; the GestureGuide moves the phase.
## HUD-03, ARC-19.

const PHASE: StringName = &"phase"

## The shader that draws the gesture's picture.
@export var icon: Shader
## What the gesture is, in a few words.
@export var text: String
## Where in its loop the picture stands when it does not move.
@export_range(0.0, 1.0, 0.01) var still_phase: float = 0.5
## Whether a line sets the row apart from the one above: not on the first row.
@export var has_divider: bool = true

@onready var _divider: ColorRect = %Divider
@onready var _picture: ColorRect = %Picture
@onready var _text: Label = %Text
@onready var _drawing: ShaderMaterial = _picture.material


func _ready() -> void:
	_drawing.shader = icon
	_text.text = text
	_divider.visible = has_divider
	show_still()


## Shows the picture at [param phase] of its loop: 0 at its start, 1 at its end.
func show_phase(phase: float) -> void:
	_drawing.set_shader_parameter(PHASE, phase)


## Shows the picture standing still, mid-gesture.
func show_still() -> void:
	show_phase(still_phase)


## Draws the picture and the text in [param ink], the line above them [param divider_opacity]
## solid, and sets the text [param text_size] tall.
func use_look(ink: Color, divider_opacity: float, text_size: int) -> void:
	_picture.color = ink
	_text.modulate = ink
	_text.add_theme_font_size_override(&"font_size", text_size)
	_divider.color = Color(ink, divider_opacity)
