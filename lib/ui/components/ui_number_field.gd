class_name UiNumberField
extends UiPanel
## A number with a minus and a plus: a depth, a layer, a turn. At an end, that side's button
## is disabled. A button held down goes on stepping. For a few counted steps: a range that
## is felt, not counted, is a UiSlider. A value given from code is shown and says nothing.
## ARC-21, ARC-11.

## The player stepped the value.
signal value_changed(value: float)

## The least it can be.
@export var min_value: float = 0.0:
	set(new_value):
		min_value = new_value
		_show()
## The most it can be.
@export var max_value: float = 10.0:
	set(new_value):
		max_value = new_value
		_show()
## How much a press adds or takes.
@export var step: float = 1.0:
	set(new_value):
		step = new_value
		_show()
## The value it shows.
@export var value: float = 0.0:
	set(new_value):
		value = clampf(new_value, min_value, max_value)
		_show()
## How many decimals the number is written with.
@export_range(0, 4, 1) var decimals: int = 0:
	set(new_value):
		decimals = new_value
		_show()
## What is written after the number: a unit.
@export var suffix: String = "":
	set(new_value):
		suffix = new_value
		_show()
## How long a button is held before it steps again.
@export_range(0.1, 2.0, 0.05, "suffix:s") var repeat_delay: float = 0.4
## How long between two steps of a button held down.
@export_range(0.02, 1.0, 0.01, "suffix:s") var repeat_interval: float = 0.08

## Which way the button held down steps: -1, 1, or 0 when none is.
var _held_way: int = 0
## Whether the button held down has stepped by itself, so its lift does not step again.
var _has_repeated: bool = false

@onready var _minus: UiIconButton = %Minus
@onready var _plus: UiIconButton = %Plus
@onready var _label: Label = %Value
@onready var _repeat: Timer = %Repeat


func _ready() -> void:
	super()
	_minus.pressed.connect(_on_button_pressed.bind(-1))
	_plus.pressed.connect(_on_button_pressed.bind(1))
	_minus.held.connect(_on_button_held.bind(-1))
	_plus.held.connect(_on_button_held.bind(1))
	_repeat.timeout.connect(_on_repeat_timeout)


## Returns the value as it is written.
func get_value_text() -> String:
	return ("%." + str(decimals) + "f") % value + suffix


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_label.text = get_value_text()
	_minus.is_disabled = value <= min_value
	_plus.is_disabled = value >= max_value


func _step(way: int) -> void:
	var stepped: float = clampf(value + way * step, min_value, max_value)
	if is_equal_approx(stepped, value):
		return
	value = stepped
	value_changed.emit(value)


func _on_button_pressed(way: int) -> void:
	if not _has_repeated:
		_step(way)
	_has_repeated = false


func _on_button_held(is_held: bool, way: int) -> void:
	_held_way = way if is_held else 0
	if is_held:
		_has_repeated = false
		_repeat.start(repeat_delay)
	else:
		_repeat.stop()


func _on_repeat_timeout() -> void:
	_has_repeated = true
	_step(_held_way)
	# A step that reaches an end disables its button, which lets go of it.
	if _held_way != 0:
		_repeat.start(repeat_interval)
