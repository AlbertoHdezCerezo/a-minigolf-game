class_name UiWindow
extends Control
## A card over the screen with a title, a way out and room for content: a list to pick
## from, a question. Open, it shades what is behind it and takes every press and the
## pointer, and every key pressed: a press beside the card closes it, and so do its cross
## and Esc. It fades in and rises a little, or shows at once when the player asks for less
## motion. Its card is a panel of the card surface, drawn with the material it is given; one
## that keeps its own colours needs the theme for those colours, which whoever wires the UI
## gives it. ARC-21, ARC-11, PLAT-11.

## It closed, whichever way.
signal closed

## Its title.
@export var title: String = "":
	set(value):
		title = value
		_show()
## Whether it shades what is behind it and takes the presses beside its card.
@export var is_modal: bool = true
## What its card is drawn with, such as a glass. Given before it enters the tree.
@export var card_material: Material
## The colour it shades what is behind it with.
@export var shade: Color = Color(0.0, 0.0, 0.0, 0.2)
## How far below its place the card starts as it opens.
@export_range(0.0, 64.0, 1.0, "suffix:px") var rise: float = 8.0

## The theme what is on its card is drawn with: the one for the card's own colours.
var content_theme: Theme:
	set(value):
		content_theme = value
		if is_node_ready():
			_content.theme = content_theme

var _is_open: bool = false
## How much of it shows: 0 away, 1 fully there.
var _presence: float = 0.0
var _reveal: Tween
var _press: UiPress = UiPress.new()

@onready var _card: UiPanel = %Card
@onready var _content: VBoxContainer = %Content
@onready var _title: Label = %Title
@onready var _close: UiIconButton = %Close
@onready var _body: MarginContainer = %Body


func _init() -> void:
	# It covers the screen, and takes nothing until it is open.
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_press, false, INTERNAL_MODE_BACK)


func _enter_tree() -> void:
	# The card keeps its own copy of the material it enters the tree with.
	var card: Control = get_node(^"Card")
	if card_material != null and card.material == null:
		card.material = card_material


func _ready() -> void:
	_content.theme = content_theme
	_close.pressed.connect(close)
	_press.lifted.connect(_on_press_lifted)
	_card.resized.connect(_place_card)
	# It takes no more room than its content, which may need less than before.
	_card.minimum_size_changed.connect(_place_card)
	resized.connect(_place_card)
	_show()
	_show_presence(0.0)


func _draw() -> void:
	if is_modal:
		draw_rect(Rect2(Vector2.ZERO, size), Color(shade, shade.a * _presence))


## Esc when it leaves the keys alone, and what stands for Esc on something with no keys.
func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Shading what is behind it, it keeps the keys from it too. A key let go is left alone, so
## none that was held stays so.
func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open or not is_modal or not event.is_pressed():
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
	get_viewport().set_input_as_handled()


## Whether it is open, or on its way there.
func is_open() -> bool:
	return _is_open


## Returns where to put its content, under its title.
func get_body() -> MarginContainer:
	return _body


## Shows it over the screen.
func open() -> void:
	if _is_open:
		return
	_is_open = true
	mouse_filter = MOUSE_FILTER_STOP if is_modal else MOUSE_FILTER_IGNORE
	_reveal_card()


## Takes it away, and says so.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	mouse_filter = MOUSE_FILTER_IGNORE
	_press.call_off()
	_reveal_card()
	closed.emit()


func _show() -> void:
	if is_node_ready():
		_title.text = title


func _place_card() -> void:
	_card.reset_size()
	_card.position = ((size - _card.size) / 2.0).floor() + Vector2(0.0, rise * (1.0 - _presence))


## Brings the card in or takes it away, from wherever it is.
func _reveal_card() -> void:
	if _reveal:
		_reveal.kill()
	var presence: float = 1.0 if _is_open else 0.0
	var time: float = UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)
	if time <= 0.0:
		_show_presence(presence)
		return
	_reveal = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reveal.tween_method(_show_presence, _presence, presence, time * absf(presence - _presence))


func _show_presence(presence: float) -> void:
	_presence = presence
	visible = presence > 0.0
	_content.modulate.a = presence
	_card.opacity = presence
	_place_card()
	queue_redraw()


## A finger that went down on it lifted: beside the card, that closes it.
func _on_press_lifted(at: Vector2) -> void:
	var on_card: Vector2 = _card.get_global_transform_with_canvas().affine_inverse() * at
	if not Rect2(Vector2.ZERO, _card.size).has_point(on_card):
		close()
