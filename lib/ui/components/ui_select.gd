class_name UiSelect
extends UiButton
## One of many, shown as the one picked until it is opened: a biome, a variant. Closed, it
## is a button with the picked option and a chevron. Open, its options drop under it as a
## stack of pills, inside the screen: the picked one filled with the ink. A press outside
## it, or Esc, closes it and picks nothing. An option picked from code is shown and says
## nothing. Its scene holds a disabled DraggableControl named Wiring: the router and the
## fingertip size given to it reach the pills it makes. ARC-21, ARC-11, PLAT-11.

## The player picked another option.
signal picked(index: int)

const PILL: PackedScene = preload("res://lib/ui/components/ui_button.tscn")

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
## Which presses the pills of its menu win: above what the menu covers.
@export var menu_priority: int = 20

var _pills: Array[UiButton] = []
## The router it follows while it is open.
var _router: DragInputRouter

@onready var _chevron: TextureRect = %Chevron
@onready var _menu: MarginContainer = %Menu
@onready var _pill_box: VBoxContainer = %Pills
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


## Returns the pill of the option at [param index].
func get_option(index: int) -> UiButton:
	return _pills[index]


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
	for index: int in _pills.size():
		_pills[index].is_on = index == picked_index


## Its chevron sits nearer the edge than its words would, as an icon does on the other side.
func _pad(margins: Dictionary[StringName, int]) -> void:
	margins[MARGIN_RIGHT] = maxi(margins[MARGIN_RIGHT] - icon_pull, 0)
	super(margins)


func _has_picked() -> bool:
	return picked_index >= 0 and picked_index < options.size()


## Makes a pill for each option again.
func _build() -> void:
	if not is_node_ready():
		return
	for pill: UiButton in _pills:
		_pill_box.remove_child(pill)
		pill.queue_free()
	_pills.clear()
	for index: int in options.size():
		var pill: UiButton = PILL.instantiate()
		pill.text = options[index]
		pill.kind = Kind.SURFACE
		pill.router = _wiring.router
		pill.input_config = _wiring.input_config
		pill.press_priority = menu_priority
		pill.pressed.connect(_on_pill_pressed.bind(index))
		_pill_box.add_child(pill)
		_pills.append(pill)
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
	var is_mine: bool = taker != null and (taker.control == self or taker.control in _pills)
	if not is_mine:
		close()


func _on_pressed() -> void:
	if is_open():
		close()
	else:
		open()


func _on_pill_pressed(index: int) -> void:
	close()
	if index == picked_index:
		return
	picked_index = index
	picked.emit(index)
