class_name StickerBar
extends Node3D
## A row of places for stickers, with its name over it: the more are stuck, the higher its value. A
## tap on a place fills the row up to it, a tap on the last sticker peels it, and a finger that
## slides along the row sticks and peels as it goes. It knows nothing of what its value is for. Its
## page moves it. FRONT-06, FRONT-09.

## The player changed it: [param value] stickers are stuck now.
signal value_changed(value: int)
## A finger is at [param at] on it, or has left it.
signal touched(at: Vector2)
signal let_go

## The translation key of its name.
@export var title: String
## The picture on its stickers, and the same one as printed on the paper.
@export var icon: Texture2D
@export var printed_icon: Texture2D
## The colour of its stickers.
@export var tint: StickerConfig.Tint = StickerConfig.Tint.BLUE
@export var config: StickerBarConfig

## How many stickers are stuck.
var value: int = 0
## Off, it takes no finger.
var is_enabled: bool = false:
	set(is_on):
		is_enabled = is_on
		if is_node_ready():
			_drag.enabled = is_on

var _places: Array[StickerPlace] = []
## Whether the finger on it slides, and does not tap.
var _is_sliding: bool = false

@onready var _drag: PaperDrag = %PaperDrag


## Its prints are drawn as they enter, so they are filled in before.
func _enter_tree() -> void:
	if is_node_ready():
		return
	(%Title as Label).text = title
	(%PrintedIcon as TextureRect).texture = printed_icon
	var look: StickerLookConfig = IconSticker.CONFIG.stuck_icon
	look.paint(%Rim as ColorRect, %Color as Panel, IconSticker.CONFIG.get_color(tint))
	var drawing: TextureRect = %Icon
	drawing.texture = icon
	drawing.size = Vector2.ONE * look.icon_size
	drawing.position = (look.size - drawing.size) / 2.0


func _ready() -> void:
	_places.assign(find_children("*", "StickerPlace", false))
	_drag.enabled = is_enabled
	_drag.drag_started.connect(_on_paper_drag_drag_started)
	_drag.drag_moved.connect(_on_paper_drag_drag_moved)
	_drag.drag_ended.connect(_on_paper_drag_drag_ended)
	_drag.drag_cancelled.connect(let_go.emit.unbind(1))


## Has [param to] stickers stuck at once, without telling anyone.
func put(to: int) -> void:
	value = clampi(to, 0, _places.size())
	for index: int in _places.size():
		_places[index].put(index < value)


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	for place: StickerPlace in _places:
		place.step(delta)


func is_moving() -> bool:
	return _places.any(func(place: StickerPlace) -> bool: return place.is_moving())


## The player asks for [param to] stickers. They move one after another, the nearest first.
func _change(to: int) -> void:
	if to == value:
		return
	if Settings.reduces_motion():
		put(to)
	else:
		var is_to_stick: bool = to > value
		for index: int in range(mini(to, value), maxi(to, value)):
			var turn: int = index - value if is_to_stick else value - 1 - index
			_places[index].move(is_to_stick, turn * config.step_time)
		value = to
	value_changed.emit(value)


## Returns the place nearest to [param at], counted from 0.
func _place_at(at: Vector2) -> int:
	var along: float = PaperStage.point_on(self, at).x
	var nearest: int = 0
	for index: int in _places.size():
		var is_nearer: bool = (
			absf(_places[index].position.x - along) < absf(_places[nearest].position.x - along)
		)
		if is_nearer:
			nearest = index
	return nearest


## Returns how many stickers a finger that slid to [param at] asks for: none past the left end.
func _value_at(at: Vector2) -> int:
	return 0 if PaperStage.point_on(self, at).x < _drag.area.position.x else _place_at(at) + 1


func _on_paper_drag_drag_started(drag: DragData) -> void:
	_is_sliding = false
	touched.emit(drag.position)


func _on_paper_drag_drag_moved(drag: DragData) -> void:
	touched.emit(drag.position)
	if absf(drag.position.x - drag.start_position.x) > config.tap_reach:
		_is_sliding = true
	if _is_sliding:
		_change(_value_at(drag.position))


func _on_paper_drag_drag_ended(drag: DragData) -> void:
	let_go.emit()
	if _is_sliding or not _drag.has_point(drag.position):
		return
	var place: int = _place_at(drag.position)
	_change(place if place + 1 == value else place + 1)
