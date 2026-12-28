class_name UiTabStrip
extends Container
## A row of tabs over a line, one of them picked, after a button for a new one. It shows
## the tabs it is told and asks for what the person does: a press on a tab picks it and a
## press on its cross asks to close it. The picked tab stands on its line, filled. Where
## there is no room for every tab they scroll sideways, with the wheel or a drag, and a
## tab newly picked is brought into view. ARC-21, ARC-11.

## The person picked the tab at [param index].
signal picked(index: int)
## The person asked to close the tab at [param index].
signal close_requested(index: int)
## The person asked for a new tab.
signal new_requested

const TAB: PackedScene = preload("res://lib/ui/components/ui_tab.tscn")
const SEPARATION: StringName = &"separation"

## What its button does, in a few words, for a tip.
@export var new_hint: String = "":
	set(value):
		new_hint = value
		_show()
## What the cross of a tab does, in a few words, for a tip.
@export var close_hint: String = "":
	set(value):
		close_hint = value
		_show()
## The space between its tabs, and between its button and them.
@export_range(0, 32, 1, "suffix:px") var gap: int = 4:
	set(value):
		gap = value
		_show()
## How thick the line under its tabs is.
@export_range(0.5, 8.0, 0.5, "suffix:px") var line_width: float = 1.5:
	set(value):
		line_width = value
		queue_redraw()

## The tabs shown, from the left.
var _tabs: Array[UiTab] = []
@onready var _scroll: UiScrollArea = %Scroll
@onready var _tab_box: HBoxContainer = %Tabs
@onready var _new: UiIconButton = %New


func _ready() -> void:
	_new.pressed.connect(new_requested.emit)
	_tab_box.minimum_size_changed.connect(queue_sort)
	_show()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			_lay_out()
		NOTIFICATION_THEME_CHANGED:
			queue_redraw()
		_:
			pass


func _get_minimum_size() -> Vector2:
	if not is_node_ready():
		return Vector2.ZERO
	var button: Vector2 = _new.get_combined_minimum_size()
	return Vector2(button.x, maxf(button.y, _tab_box.get_combined_minimum_size().y))


func _draw() -> void:
	var at: float = size.y - line_width / 2.0
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	draw_line(Vector2(0.0, at), Vector2(size.x, at), ink, line_width)


## Shows a tab for each of [param titles], from the left, with the one at
## [param picked_index] picked, a dot on those at [param dotted], and the tip of each
## from [param hints].
func show_tabs(
	titles: PackedStringArray,
	picked_index: int,
	dotted: PackedInt32Array = PackedInt32Array(),
	hints: PackedStringArray = PackedStringArray()
) -> void:
	var is_other_pick: bool = titles.size() != _tabs.size()
	while _tabs.size() < titles.size():
		_add_tab()
	while _tabs.size() > titles.size():
		var gone: UiTab = _tabs.pop_back()
		_tab_box.remove_child(gone)
		gone.queue_free()
	for index: int in _tabs.size():
		var tab: UiTab = _tabs[index]
		tab.title = titles[index]
		is_other_pick = is_other_pick or tab.is_picked != (index == picked_index)
		tab.is_picked = index == picked_index
		tab.has_dot = index in dotted
		tab.hint = hints[index] if index < hints.size() else ""
	# Once the tabs have their places, on the next frame.
	if (
		is_other_pick
		and is_inside_tree()
		and not get_tree().process_frame.is_connected(_reveal_picked)
	):
		get_tree().process_frame.connect(_reveal_picked, CONNECT_ONE_SHOT)


## Returns the tab at [param index].
func get_tab(index: int) -> UiTab:
	return _tabs[index]


## Returns how many tabs it shows.
func get_tab_count() -> int:
	return _tabs.size()


func _show() -> void:
	if not is_node_ready():
		return
	_new.hint = new_hint
	_tab_box.add_theme_constant_override(SEPARATION, gap)
	for tab: UiTab in _tabs:
		tab.close_hint = close_hint
	queue_sort()


## Puts its button first and gives the tabs the room it leaves.
func _lay_out() -> void:
	var button: float = _new.get_combined_minimum_size().x
	var room: float = maxf(size.x - button - gap, 0.0)
	fit_child_in_rect(_new, Rect2(0.0, 0.0, button, size.y))
	fit_child_in_rect(_scroll, Rect2(button + gap, 0.0, room, size.y))


func _add_tab() -> void:
	var tab: UiTab = TAB.instantiate()
	tab.close_hint = close_hint
	tab.pressed.connect(_on_tab_pressed.bind(tab))
	tab.close_requested.connect(_on_tab_close_requested.bind(tab))
	_tab_box.add_child(tab)
	_tabs.append(tab)


func _reveal_picked() -> void:
	for tab: UiTab in _tabs:
		if tab.is_picked:
			_scroll.ensure_control_visible(tab)


func _on_tab_pressed(tab: UiTab) -> void:
	if not tab.is_picked:
		picked.emit(_tabs.find(tab))


func _on_tab_close_requested(tab: UiTab) -> void:
	close_requested.emit(_tabs.find(tab))
