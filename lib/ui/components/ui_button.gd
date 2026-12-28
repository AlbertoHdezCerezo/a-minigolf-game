class_name UiButton
extends UiPressable
## A pill with words, and if it is given them an icon, a round sample of a gradient and a
## key cap: the text button of a UI. It is as tall as a step of the theme's control sizes
## and as wide as what it holds. It never reads a key: the key cap only shows what the
## screen listens for. ARC-21, ARC-11, PLAT-11.

## Its words.
@export var text: String = "":
	set(value):
		text = value
		_show()
## The icon before its words, if any.
@export var icon: Texture2D:
	set(value):
		icon = value
		_show()
## The gradient a round sample of is shown before its icon and its words, if any: the sky
## of a biome. The sample sits at the left, and the words take the middle of the room
## that is left.
@export var gradient: Gradient:
	set(value):
		gradient = value
		_show()
## The key that does the same, shown after its words.
@export var key_hint: String = "":
	set(value):
		key_hint = value
		_show()
## How tall it is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_show()
## How much of its height its icon takes.
@export_range(0.1, 1.0, 0.05) var icon_share: float = 0.6:
	set(value):
		icon_share = value
		_show()

## How much nearer the edge its icon sits than its words would.
@export_range(0, 16, 1, "suffix:px") var icon_pull: int = 2:
	set(value):
		icon_pull = value
		_show()

## The sample of its gradient, made when it is first given one.
var _sample: UiGradientSwatch

@onready var _icon: UiIcon = %Icon
@onready var _label: Label = %Text
@onready var _key: UiKeyHint = %Key


func _show() -> void:
	super()
	if not is_node_ready():
		return
	var height: float = UiThemeConfig.control_height_in(self, size_step)
	custom_minimum_size.y = height
	var content: Color = get_content_color()
	_label.text = text
	_label.visible = not text.is_empty()
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, content)
	_icon.picture = icon
	_icon.visible = icon != null
	_icon.custom_minimum_size = Vector2.ONE * roundf(height * icon_share)
	_icon.self_modulate = content
	_show_sample(roundf(height * icon_share))
	_key.key = key_hint
	_key.is_inverse = is_filled()


## Shows the sample of its gradient, [param side] wide and tall, or none.
func _show_sample(side: float) -> void:
	if gradient != null and _sample == null:
		_sample = UiGradientSwatch.new()
		_sample.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var content: Node = _icon.get_parent()
		content.add_child(_sample)
		content.move_child(_sample, 0)
	if _sample == null:
		return
	_sample.visible = gradient != null
	_sample.gradient = gradient
	_sample.custom_minimum_size = Vector2(side, side)
	# Beside a sample its words take the middle of the room that is left.
	_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL if gradient != null else Control.SIZE_FILL
	)
	_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if gradient != null else HORIZONTAL_ALIGNMENT_LEFT
	)


func _pad(margins: Dictionary[StringName, int]) -> void:
	if icon != null:
		margins[MARGIN_LEFT] = maxi(margins[MARGIN_LEFT] - icon_pull, 0)
	super(margins)
