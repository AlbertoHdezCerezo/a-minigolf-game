class_name UiWindow
extends Control
## A card over the screen with a title, a way out and room for content: a list to pick
## from, a question. Open, it shades what is behind it and takes every press, though the
## pointer still passes over what it covers: one beside
## the card closes it, and so do its cross and Esc. It fades in and rises a little, or
## shows at once when the player asks for less motion. Its card is a panel of the card
## surface, drawn with the material it is given; one that keeps its own colours needs the
## theme for those colours, which whoever wires the UI gives it. ARC-21, ARC-11, PLAT-11.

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
## Which presses it wins while it is open: above what it covers. What is on its card wins
## over it.
@export var layer: int = 10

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

@onready var _card: UiPanel = %Card
@onready var _content: VBoxContainer = %Content
@onready var _title: Label = %Title
@onready var _close: UiIconButton = %Close
@onready var _body: MarginContainer = %Body
@onready var _scrim: DraggableControl = %Scrim


func _init() -> void:
	# It covers the screen and passes the pointer's events on: its scrim takes the presses.
	mouse_filter = MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_tree_node_added)
	# The card keeps its own copy of the material it enters the tree with.
	var card: Control = get_node(^"Card")
	if card_material != null and card.material == null:
		card.material = card_material


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_tree_node_added)


func _ready() -> void:
	for node: Node in _card.find_children("*", "Draggable", true, false):
		_raise(node as Draggable)
	_content.theme = content_theme
	_close.pressed.connect(close)
	_scrim.drag_ended.connect(_on_scrim_drag_ended)
	_scrim.priority = layer
	_scrim.enabled = false
	_card.resized.connect(_place_card)
	resized.connect(_place_card)
	_show()
	_show_presence(0.0)


func _draw() -> void:
	if is_modal:
		draw_rect(Rect2(Vector2.ZERO, size), Color(shade, shade.a * _presence))


func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed(&"ui_cancel"):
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
	_scrim.enabled = is_modal
	_reveal_card()


## Takes it away, and says so.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_scrim.enabled = false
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


func _on_scrim_drag_ended(drag: DragData) -> void:
	if not _card.get_global_rect().has_point(drag.position):
		close()


## What is on the card wins its presses over the scrim.
func _raise(draggable: Draggable) -> void:
	draggable.priority = maxi(draggable.priority, layer + 1)


## Something entered the tree: on the card, it is put over the scrim too.
func _on_tree_node_added(node: Node) -> void:
	if node is Draggable and is_node_ready() and _card.is_ancestor_of(node):
		_raise(node as Draggable)
