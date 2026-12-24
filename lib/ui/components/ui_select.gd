class_name UiSelect
extends UiButton
## One of many, shown as the one picked until it is opened: a biome, a variant. Closed, it
## is a button with the picked option and a chevron. Open, its options drop under it as a
## stack of pills, inside the screen: the picked one filled with the ink. A press outside
## it, or Esc, closes it and picks nothing. An option picked from code is shown and says
## nothing. Given a gradient for each option, it shows a round sample of it in front of
## the option's words, at the left, with the words in the middle. ARC-21, ARC-11, PLAT-11.

## The player picked another option.
signal picked(index: int)

const PILL: PackedScene = preload("res://lib/ui/components/ui_button.tscn")

## The words of each option.
@export var options: PackedStringArray = []:
	set(value):
		options = value
		_build()
## A gradient for each option, or none: a sample of it goes in front of its words.
@export var swatches: Array[Gradient] = []:
	set(value):
		swatches = value
		_build()
## The option that is picked.
@export var picked_index: int = 0:
	set(value):
		picked_index = value
		_show()
## The space between it and its menu.
@export_range(0, 24, 1, "suffix:px") var menu_gap: int = 4

var _pills: Array[UiButton] = []
## The samples of the options that have one.
var _pill_swatches: Array[UiGradientSwatch] = []
## The sample of the picked option.
var _swatch: UiGradientSwatch

@onready var _chevron: TextureRect = %Chevron
@onready var _menu: MarginContainer = %Menu
@onready var _pill_box: VBoxContainer = %Pills


func _ready() -> void:
	_swatch = UiGradientSwatch.new()
	super()
	_menu.visible = false
	set_process(false)
	set_process_input(false)
	pressed.connect(_on_pressed)
	add_leading(_swatch)
	_menu.minimum_size_changed.connect(_place_menu)
	_build()


func _process(_delta: float) -> void:
	# Its menu is not laid out with it, so it follows it as what holds it scrolls.
	_place_menu()


## While it is open, a press that is neither on it nor on its menu closes it.
func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed:
		return
	var on_it: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
	var on_menu: Vector2 = (
		_menu.get_global_transform_with_canvas().affine_inverse() * touch.position
	)
	var is_mine: bool = _has_point(on_it) or Rect2(Vector2.ZERO, _menu.size).has_point(on_menu)
	if not is_mine:
		close()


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
	set_process(true)
	set_process_input(true)
	_place_menu()


## Hides its menu.
func close() -> void:
	_menu.visible = false
	is_on = false
	set_process(false)
	set_process_input(false)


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
	_fit_swatch(_swatch)
	for swatch: UiGradientSwatch in _pill_swatches:
		_fit_swatch(swatch)
	_swatch.visible = _has_picked() and picked_index < swatches.size()
	_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if _swatch.visible else HORIZONTAL_ALIGNMENT_LEFT
	)
	if _swatch.visible:
		_swatch.gradient = swatches[picked_index]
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
	_pill_swatches.clear()
	for index: int in options.size():
		var pill: UiButton = PILL.instantiate()
		pill.text = options[index]
		pill.kind = Kind.SURFACE
		pill.pressed.connect(_on_pill_pressed.bind(index))
		_pill_box.add_child(pill)
		if index < swatches.size():
			var swatch := UiGradientSwatch.new()
			swatch.gradient = swatches[index]
			pill.add_leading(swatch)
			_pill_swatches.append(swatch)
		_pills.append(pill)
	_show()


## Makes [param swatch] as large as an icon of the button.
func _fit_swatch(swatch: UiGradientSwatch) -> void:
	var side: float = roundf(UiThemeConfig.control_height_in(self, size_step) * icon_share)
	swatch.custom_minimum_size = Vector2(side, side)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER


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
