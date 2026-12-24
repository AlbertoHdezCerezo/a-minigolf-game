class_name UiSelect
extends UiButton
## One of many, shown as the one picked until it is opened: a biome, a variant. Closed, it
## is a button with the picked option and a chevron. Open, a menu of rows drops under it,
## inside the screen. A press outside it, or Esc, closes it and picks nothing. An option
## picked from code is shown and says nothing. Its scene holds a disabled DraggableControl
## named Wiring: the router and the fingertip size given to it reach the rows it makes.
## ARC-21, ARC-11, PLAT-11.

## The player picked another option.
signal picked(index: int)

const ROW: PackedScene = preload("res://lib/ui/components/ui_list_row.tscn")

## The words of each option.
@export var options: PackedStringArray = []:
	set(value):
		options = value
		_build()
## The option that is picked.
@export var picked_index: int = 0:
	set(value):
		picked_index = value
		_show()
## The space between it and its menu.
@export_range(0, 24, 1, "suffix:px") var menu_gap: int = 4
## Which presses the rows of its menu win: above what the menu covers.
@export var menu_priority: int = 20

var _rows: Array[UiListRow] = []
## The router it follows while it is open.
var _router: DragInputRouter

@onready var _chevron: TextureRect = %Chevron
@onready var _menu: UiPopup = %Menu
@onready var _row_box: VBoxContainer = %Rows
@onready var _wiring: DraggableControl = %Wiring


func _ready() -> void:
	super()
	_menu.visible = false
	set_process(false)
	pressed.connect(_on_pressed)
	_menu.minimum_size_changed.connect(_place_menu)
	_build()


func _exit_tree() -> void:
	_listen_to_router(false)


func _process(_delta: float) -> void:
	# Its menu is not laid out with it, so it follows it as what holds it scrolls.
	_place_menu()


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Whether its menu shows.
func is_open() -> bool:
	return is_node_ready() and _menu.visible


## Shows its menu under it.
func open() -> void:
	_menu.visible = true
	is_on = true
	_listen_to_router(true)
	set_process(true)
	_place_menu()


## Hides its menu.
func close() -> void:
	_menu.visible = false
	is_on = false
	_listen_to_router(false)
	set_process(false)


## Returns the row of the option at [param index].
func get_row(index: int) -> UiListRow:
	return _rows[index]


func _show() -> void:
	var words: String = options[picked_index] if _has_picked() else ""
	if text != words:
		# Setting the text shows it all again.
		text = words
		return
	super()
	if not is_node_ready():
		return
	_chevron.self_modulate = get_content_color()
	for index: int in _rows.size():
		_rows[index].is_picked = index == picked_index


func _has_picked() -> bool:
	return picked_index >= 0 and picked_index < options.size()


## Makes a row for each option again.
func _build() -> void:
	if not is_node_ready():
		return
	for row: UiListRow in _rows:
		_row_box.remove_child(row)
		row.queue_free()
	_rows.clear()
	for index: int in options.size():
		var row: UiListRow = ROW.instantiate()
		row.title = options[index]
		row.is_on_ink = true
		row.size_step = UiScalesConfig.ControlSize.SM
		row.router = _wiring.router
		row.input_config = _wiring.input_config
		row.press_priority = menu_priority
		row.pressed.connect(_on_row_pressed.bind(index))
		_row_box.add_child(row)
		_rows.append(row)
	_show()


## Puts the menu under the button, as wide at least, and inside the screen.
func _place_menu() -> void:
	if not is_open():
		return
	_menu.size = Vector2(maxf(_menu.get_combined_minimum_size().x, size.x), 0.0)
	var screen: Vector2 = get_viewport_rect().size
	var under: Vector2 = global_position + Vector2(0.0, size.y + menu_gap)
	if under.y + _menu.size.y > screen.y:
		under.y = global_position.y - menu_gap - _menu.size.y
	under.x = clampf(under.x, 0.0, maxf(screen.x - _menu.size.x, 0.0))
	_menu.global_position = under


## While it is open it follows every press of the router, to close on one beside it.
func _listen_to_router(is_on_now: bool) -> void:
	if _router != null and _router.drag_started.is_connected(_on_router_drag_started):
		_router.drag_started.disconnect(_on_router_drag_started)
	_router = _wiring.router if is_on_now and is_node_ready() else null
	if _router != null:
		_router.drag_started.connect(_on_router_drag_started)


## A press began somewhere: one that is neither on it nor on its menu closes it.
func _on_router_drag_started(drag: DragData) -> void:
	var taker: DraggableControl = drag.taker as DraggableControl
	var is_mine: bool = taker != null and (taker.control == self or taker.control in _rows)
	if not is_mine:
		close()


func _on_pressed() -> void:
	if is_open():
		close()
	else:
		open()


func _on_row_pressed(index: int) -> void:
	close()
	if index == picked_index:
		return
	picked_index = index
	picked.emit(index)
