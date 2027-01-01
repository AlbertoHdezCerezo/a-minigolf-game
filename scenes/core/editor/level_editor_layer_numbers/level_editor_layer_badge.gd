class_name LevelEditorLayerBadge
extends Node3D
## The number of a layer on a round badge that faces the camera: dark for the layer being
## edited, light for the others. EDIT-05.

const _COLOR: StringName = &"color"
const _SIZE: StringName = &"size"

## Its colours: the ink and its inverse.
@export var scheme: UiColourSchemeConfig
## How tall it is.
@export_range(0.01, 0.2, 0.005, "suffix:m") var height: float = 0.05
## How much wider it is for a number of two digits.
@export_range(1.0, 2.0, 0.05) var two_digit_stretch: float = 1.3
## How much of its height a digit takes.
@export_range(0.1, 1.0, 0.01) var digit_share: float = 0.62

@onready var _disc: MeshInstance3D = %Disc
@onready var _number: Label3D = %Number


## Returns how wide and how tall it is with the number of [param layer].
func size_for(layer: int) -> Vector2:
	return Vector2(height if layer < 10 else height * two_digit_stretch, height)


## Shows the number of [param layer].
func show_layer(layer: int) -> void:
	_number.text = str(layer)
	_number.pixel_size = height * digit_share / _number.font_size
	_disc.set_instance_shader_parameter(_SIZE, size_for(layer))


## Shows whether it is on the layer being edited.
func set_active(is_active: bool) -> void:
	_number.modulate = scheme.ink_inverse if is_active else scheme.ink
	_disc.set_instance_shader_parameter(_COLOR, scheme.ink if is_active else scheme.ink_inverse)
