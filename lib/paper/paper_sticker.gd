class_name PaperSticker
extends Node3D
## A sticker that works as a button: it sinks when a finger goes down on it, comes back when
## the finger slides off it, and acts when the finger lifts on it. One of its corners peels: it
## goes down a little under a mouse, sticks down flat when pressed, and peels again after.
## Its Draggable takes its drags from the router of whoever wires it. FRONT-06, ARC-11.

## It was pressed: the finger lifted on it.
signal pressed
## Its corner is pressed down flat.
signal stuck_down
## Its corner begins to peel again after it was.
signal peeled

const LOOK: PaperLookConfig = preload("res://lib/paper/paper_look.tres")
## With less than this share of its peel left, its corner counts as stuck down.
const _STUCK_BELOW: float = 0.05

## What is printed on it. Its size is the sticker's, but for a round one.
@export var printed: PaperPrint
## Its size. A round sticker is as wide as it is high, with corners of half that.
@export var size: Vector2 = Vector2(168.0, 56.0)
@export_range(0.0, 100.0, 0.5) var corner_radius: float = 16.0
## The sheet it is stuck to, whose bend it follows.
@export var ground: PaperSheet
## The shadow of that sheet, when the sticker hangs over its edge: they share it. Both
## come to the stage together.
@export var ground_shadow: PaperShadow
## Wins the finger over what it lies on that also takes one.
@export var priority: int = 0
@export_group("Peel")
## The corner that peels.
@export var corner: Corner = CORNER_BOTTOM_RIGHT
## How far and how high it peels, as shares of the usual: no two stickers peel the same.
@export_range(0.0, 2.0, 0.05) var reach_share: float = 1.0
@export_range(0.0, 2.0, 0.05) var height_share: float = 1.0
## How glossy it is, and how much its bend shows, as a share of the usual.
@export_range(0.0, 3.0, 0.05) var gloss_share: float = 1.0
## How thick it is, and how far its shadow falls, as a share of the usual.
@export_range(0.05, 2.0, 0.05) var thickness_share: float = 1.0

## Off, it does not sink nor act.
var is_enabled: bool = true:
	set(value):
		if value == is_enabled:
			return
		is_enabled = value
		if is_node_ready():
			_drag.enabled = value
			if not value:
				_set_hovered(false)

## How much of it shows, from 0 to 1.
var shown: float = 1.0:
	set(value):
		shown = value
		_face.set_parameter(&"shown", value)
		_show_shadow()

var _press := Spring.new(0.0, LOOK.press_rate)
## How much of its peel is left: 1 at rest, 0 stuck down.
var _peel := Spring.new(1.0, LOOK.peel_rate, LOOK.peel_damping)
var _is_hovered: bool = false
## Pressed, its corner goes all the way down before it peels again, however short the tap.
var _is_sticking: bool = false
## Whether its corner was pressed down and has not begun to peel again.
var _is_stuck: bool = false

## What a press shrinks. The sticker itself keeps its size, and so does the area it is pressed on.
@onready var _body: Node3D = %Body
@onready var _shadow: PaperShadow = %Shadow
@onready var _face: PaperSheet = %Face
@onready var _drag: PaperDrag = %PaperDrag


func _init() -> void:
	set_process(false)


## The face and the shadow take their shape and their look before they are ready, which is before
## this is, and keep them.
func _enter_tree() -> void:
	if is_node_ready():
		return
	var face: PaperSheet = %Face
	var is_round: bool = is_equal_approx(corner_radius * 2.0, minf(size.x, size.y))
	var reach: Vector2 = LOOK.round_reach if is_round else LOOK.sticker_reach
	var height: float = LOOK.round_curl if is_round else LOOK.sticker_curl
	face.size = size
	face.corner_radius = corner_radius
	face.thickness = LOOK.sticker_thickness * thickness_share
	face.cut = LOOK.sticker_cut * thickness_share
	face.side_color = LOOK.sticker_side_color
	face.printed = printed
	face.curl = PaperCurl.of_corner(size, corner, reach * reach_share, height * height_share)
	face.crease = LOOK.crease * gloss_share
	face.bend_shading = LOOK.bend_shading * gloss_share
	face.sheen = LOOK.sheen * gloss_share
	face.ground = ground
	if ground_shadow:
		ground_shadow.hanging = face
	(%Shadow as PaperShadow).lift = face.thickness


func _ready() -> void:
	_drag.piece = self
	_drag.priority = priority
	_drag.area = Rect2(-size / 2.0, size).grow(
		LOOK.small_press_margin if size.x < LOOK.small_width else LOOK.press_margin
	)
	_drag.enabled = is_enabled
	_drag.drag_started.connect(_on_paper_drag_drag_started)
	_drag.drag_moved.connect(_on_paper_drag_drag_moved)
	_drag.drag_ended.connect(_on_paper_drag_drag_ended)
	_drag.drag_cancelled.connect(_on_paper_drag_drag_cancelled)


func _process(delta: float) -> void:
	_press.step(delta)
	_peel.step(delta)
	if _is_sticking and _peel.value < _STUCK_BELOW:
		_is_sticking = false
		_aim_peel()
	var is_pressed_home: bool = _settle(_press)
	if _settle(_peel) and is_pressed_home:
		set_process(false)
	var sunk: float = _press.value
	var pressed_size: float = lerpf(1.0, LOOK.pressed_scale, sunk)
	_body.scale = Vector3(pressed_size, pressed_size, 1.0 - LOOK.pressed_flattening * sunk)
	_show_shadow()
	_show_peel()


## Returns whether it is held down.
func is_held() -> bool:
	return _press.target > 0.0


## Returns how much of its peel is left: 1 at rest, 0 stuck down.
func get_peel() -> float:
	return maxf(_peel.value, 0.0)


## Lets its corner down a little if a mouse at [param screen_position] is on it, and up again if
## not. [constant Vector2.INF] is nowhere.
func hover(screen_position: Vector2) -> void:
	var can_be_on_it: bool = is_enabled and is_visible_in_tree() and screen_position.is_finite()
	_set_hovered(can_be_on_it and _drag.has_point(screen_position))


## Hides what of it lies past [param plane] of the stage.
func hide_past(plane: Plane) -> void:
	_face.hide_past(plane)
	_shadow.hide_past(plane)


func _show_shadow() -> void:
	_shadow.fade = shown * (1.0 - LOOK.pressed_shadow_loss * _press.value)


func _show_peel() -> void:
	_face.curl_share = get_peel()
	_shadow.follow_bend()
	if ground_shadow and ground_shadow.hanging == _face:
		ground_shadow.follow_bend()


## Puts [param spring] at rest once it is as good as there. Returns whether it is.
func _settle(spring: Spring) -> bool:
	if spring.is_moving():
		return false
	spring.animate_value(spring.target)
	return true


func _set_hovered(is_hovered: bool) -> void:
	if is_hovered == _is_hovered:
		return
	_is_hovered = is_hovered
	_aim_peel()


func _aim_peel() -> void:
	if is_held() or _is_sticking:
		_peel.target = 0.0
	else:
		_peel.target = LOOK.hovered_peel if _is_hovered else 1.0
		if _is_stuck:
			_is_stuck = false
			peeled.emit()
	set_process(true)


func _sink(is_down: bool) -> void:
	_press.target = 1.0 if is_down else 0.0
	if is_down and not _is_stuck:
		_is_stuck = true
		stuck_down.emit()
	_aim_peel()


func _on_paper_drag_drag_started(_started: DragData) -> void:
	_is_sticking = true
	_sink(true)


func _on_paper_drag_drag_moved(drag: DragData) -> void:
	var is_on_it: bool = _drag.has_point(drag.position)
	if not is_on_it:
		# Slid off, it peels at once, and no mouse is over it.
		_is_sticking = false
		_is_hovered = false
	_sink(is_on_it)


func _on_paper_drag_drag_ended(drag: DragData) -> void:
	_sink(false)
	if is_visible_in_tree() and _drag.has_point(drag.position):
		pressed.emit()


func _on_paper_drag_drag_cancelled(_cancelled: DragData) -> void:
	_is_sticking = false
	_sink(false)
