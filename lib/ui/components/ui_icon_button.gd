class_name UiIconButton
extends UiPressable
## A round button with an icon, drawn and pressed as a UiPressable is. At rest its icon is
## in the quiet ink; under the pointer or a finger the icon and the border ease to the solid
## ink. It is as tall as a step of the theme's control sizes. It can turn its icon into
## another one. ARC-21, ARC-11, PLAT-11.

## How far an icon turns as another takes its place.
const QUARTER_TURN: float = PI / 2.0

## The icon it shows, put there at once: [method show_icon] turns it into another.
@export var icon: Texture2D:
	set(value):
		icon = value
		if is_node_ready():
			show_icon(icon, false)
## How tall and wide it is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_show()
## How much of the button its icon takes.
@export_range(0.1, 1.0, 0.05) var icon_share: float = 0.75:
	set(value):
		icon_share = value
		_show()

## How far the next icon has taken the place of the current one: 0 not at all, 1 fully.
var _turn := Glide.new(self, _show_turn, Tween.TRANS_CUBIC, Tween.EASE_OUT)

@onready var _icon: UiIcon = %Icon
@onready var _next_icon: UiIcon = %NextIcon


func _ready() -> void:
	super()
	_icon.picture = icon
	_icon.resized.connect(_centre_pivots)
	_centre_pivots()
	_show_turn(0.0)


## Shows [param texture] in place of the icon it shows: the one turns into the other, or at
## once when [param is_animated] is off or the player asks for less motion. Asked again on
## its way, it goes on from where it is.
func show_icon(texture: Texture2D, is_animated: bool = true) -> void:
	var turn: float = 0.0
	var from: float = _turn.value
	if texture != _icon.picture:
		if texture != _next_icon.picture and from > 0.0:
			# A third icon asked for on the way: the turn under way is taken as done.
			_icon.picture = _next_icon.picture
			from = 0.0
		_next_icon.picture = texture
		turn = 1.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	# Part of the way takes only its part of the time.
	_turn.animate_value(turn, time * absf(turn - from) if is_animated else 0.0, from)


func _show() -> void:
	super()
	if not is_node_ready():
		return
	var side: float = UiThemeConfig.control_height_in(self, size_step)
	custom_minimum_size = Vector2(side, side)
	var icon_side: float = roundf(side * icon_share)
	if int(side - icon_side) % 2 != 0:
		# An odd space would put the icon half a pixel off the middle.
		icon_side += 1.0
	_icon.custom_minimum_size = Vector2(icon_side, icon_side)
	_next_icon.custom_minimum_size = _icon.custom_minimum_size
	var ink: Color = get_content_color(UiThemeConfig.INK_QUIET)
	_icon.self_modulate = ink
	_next_icon.self_modulate = ink


## Shows the next icon [param turn] of its way into the place of the current one.
func _show_turn(turn: float) -> void:
	_icon.modulate.a = 1.0 - turn
	_icon.rotation = turn * QUARTER_TURN
	_next_icon.modulate.a = turn
	_next_icon.rotation = (turn - 1.0) * QUARTER_TURN
	# Only as it arrives: settling puts the turn back at its start, which ends here too.
	if turn == _turn.target:
		_settle_turn()


## The turn is over: the next icon is now the one it shows.
func _settle_turn() -> void:
	if _turn.target > 0.0:
		_icon.picture = _next_icon.picture
		_turn.animate_value(0.0)
	else:
		_next_icon.picture = null


func _centre_pivots() -> void:
	_icon.pivot_offset = _icon.size / 2.0
	_next_icon.pivot_offset = _next_icon.size / 2.0
