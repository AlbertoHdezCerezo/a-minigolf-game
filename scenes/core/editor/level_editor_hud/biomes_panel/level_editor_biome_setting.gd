class_name LevelEditorBiomeSetting
extends VBoxContainer
## One number of a biome in the biomes panel: what it is called, its value in words, and
## a slider between the ends its config gives it. One that is not as it was saved has a
## dot in the accent ink after its name. It shows what it is given and says what the
## person moves it to; it changes no config. EDIT-13, ARC-21.

## The person moved the slider to [param value].
signal value_changed(value: float)

## What starts the unit of a setting among its hints.
const _SUFFIX: String = "suffix:"

## What the setting is called.
@export var label: String = "":
	set(value):
		label = value
		_show()
## Whether the value is not as it was saved.
@export var is_changed: bool = false:
	set(value):
		is_changed = value
		queue_redraw()
## How wide the dot of a changed value is.
@export_range(2.0, 16.0, 1.0, "suffix:px") var dot_size: float = 6.0
## The space between the name and its dot.
@export_range(0.0, 16.0, 1.0, "suffix:px") var dot_gap: float = 6.0

var _suffix: String = ""

@onready var _name: Label = %Name
@onready var _value: Label = %Value
@onready var _slider: UiSlider = %Slider


func _ready() -> void:
	_slider.value_changed.connect(_on_slider_value_changed)
	_show()


func _draw() -> void:
	if not is_changed:
		return
	var at := Vector2(
		_name.position.x + _name.get_minimum_size().x + dot_gap + dot_size * 0.5,
		_name.position.y + _name.size.y * 0.5
	)
	draw_circle(at, dot_size * 0.5, UiThemeConfig.ink_in(self, UiThemeConfig.INK_ACCENT))


## Returns its slider.
func get_slider() -> UiSlider:
	return _slider


## Returns its value as it is written.
func get_value_text() -> String:
	return _value.text


## Shows the setting called [param setting] of [param part]: its value, between the ends
## and in the steps and the unit the config gives it.
func show_setting(part: EditableConfig, setting: StringName) -> void:
	for property: Dictionary in ConfigValues.settings_of(part):
		if property["name"] != String(setting):
			continue
		var hint_text: String = property["hint_string"]
		var hints: PackedStringArray = hint_text.split(",")
		_suffix = ""
		for hint: String in hints:
			if hint.begins_with(_SUFFIX):
				_suffix = hint.trim_prefix(_SUFFIX)
		if hints.size() >= 3:
			_slider.min_value = hints[0].to_float()
			_slider.max_value = hints[1].to_float()
			_slider.step = hints[2].to_float()
	var value: float = part.get(setting)
	# Given the value it has, a slider under a finger would lose its place.
	if not is_equal_approx(_slider.value, value):
		_slider.value = value
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	_name.text = label
	var decimals: int = 0 if _slider.step >= 1.0 else 2
	_value.text = String.num(_slider.value, decimals).pad_decimals(decimals) + _suffix
	queue_redraw()


func _on_slider_value_changed(value: float) -> void:
	_show()
	value_changed.emit(value)
