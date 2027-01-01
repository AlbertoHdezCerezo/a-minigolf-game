class_name LanguagePicker
extends Node3D
## The languages of the game, a place for each. The one in use has its sticker: a tap on another
## sticks that one and peels the one before. Its page moves it. FRONT-09, PLAT-12.

## The player picked [param language].
signal picked(language: StringName)
## A finger is at [param at] on it, or has left it.
signal touched(at: Vector2)
signal let_go

## The language that has its sticker.
var value: StringName = &""
## Off, it takes no finger.
var is_enabled: bool = false:
	set(is_on):
		is_enabled = is_on
		if is_node_ready():
			_drag.enabled = is_on

var _places: Array[LanguagePlace] = []

@onready var _drag: PaperDrag = %PaperDrag


func _ready() -> void:
	_places.assign(find_children("*", "LanguagePlace", false))
	_drag.enabled = is_enabled
	_drag.drag_started.connect(_on_paper_drag_touched)
	_drag.drag_moved.connect(_on_paper_drag_touched)
	_drag.drag_ended.connect(_on_paper_drag_drag_ended)
	_drag.drag_cancelled.connect(let_go.emit.unbind(1))


## Has the sticker on [param language] at once, without telling anyone.
func put(language: StringName) -> void:
	value = language
	for place: LanguagePlace in _places:
		place.put(place.language == language)


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	for place: LanguagePlace in _places:
		place.step(delta)


func is_moving() -> bool:
	for place: LanguagePlace in _places:
		if place.is_moving():
			return true
	return false


func _change(language: StringName) -> void:
	if language == value:
		return
	if Settings.reduces_motion():
		put(language)
	else:
		value = language
		for place: LanguagePlace in _places:
			place.move(place.language == language, 0.0)
	picked.emit(language)


## Returns the place at [param at] on the screen, or null between them.
func _place_at(at: Vector2) -> LanguagePlace:
	for place: LanguagePlace in _places:
		if place.has_point(at):
			return place
	return null


func _on_paper_drag_touched(drag: DragData) -> void:
	touched.emit(drag.position)


func _on_paper_drag_drag_ended(drag: DragData) -> void:
	let_go.emit()
	var place: LanguagePlace = _place_at(drag.position)
	# A finger that left the one it came down on picks neither.
	if place != null and place == _place_at(drag.start_position):
		_change(place.language)
