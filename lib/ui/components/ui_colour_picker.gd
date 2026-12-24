class_name UiColourPicker
extends VBoxContainer
## Edits one colour: its code, a slider each for its hue, its saturation and its light, and
## a palette of colours to take one from. The track of each slider shows the colours a drag
## along it would give. A whole drag is one change for its owner to keep, or none when it
## is called off. The hue is kept while the colour is grey, so a drag back finds it again.
## A colour given from code is shown and says nothing. Its scene holds a disabled
## DraggableControl named Wiring: the router and the fingertip size given to it reach the
## swatches it makes. ARC-21, ARC-11.

## A finger went down on one of its sliders.
signal drag_started
## The player changed the colour.
signal colour_changed(colour: Color)
## The finger is no longer down. Not kept, the drag was called off and the colour is what
## it was when the drag started.
signal drag_ended(is_kept: bool)

const SWATCH: PackedScene = preload("res://lib/ui/components/ui_colour_swatch.tscn")
## How many colours the track of the hues is drawn from.
const HUE_STOPS: int = 7
## The saturation and the light of a hue shown as itself.
const PURE: Vector2 = Vector2(1.0, 0.5)
const DEGREES: float = 360.0
const PERCENT: float = 100.0
## The letters of a colour's code, after its hash.
const CODE_LENGTH: int = 6

## The colour it edits.
@export var colour: Color = Color.WHITE:
	set(value):
		colour = Color(value, 1.0)
		if not _is_from_sliders:
			_read_colour()
		_show()
## What the colour is of.
@export var label: String = "":
	set(value):
		label = value
		_show()
## Colours to take one from. None, and it shows no palette.
@export var palette: PackedColorArray = []:
	set(value):
		palette = value
		_build_palette()

## The colour as a hue, a saturation and a light, each from 0 to 1.
var _hue: float = 0.0
var _saturation: float = 0.0
var _light: float = 1.0
## Whether the colour is being set from the sliders, whose parts are then kept as they
## are: read back from the colour, a hue at the far end would be the one at the near end.
var _is_from_sliders: bool = false
var _colour_before: Color = Color.WHITE
var _swatches: Array[UiColourSwatch] = []

@onready var _swatch: UiColourSwatch = %Swatch
@onready var _label: Label = %Label
@onready var _code: UiTextField = %Code
@onready var _hue_slider: UiSlider = %Hue
@onready var _saturation_slider: UiSlider = %Saturation
@onready var _light_slider: UiSlider = %Light
@onready var _hue_value: Label = %HueValue
@onready var _saturation_value: Label = %SaturationValue
@onready var _light_value: Label = %LightValue
@onready var _palette: HBoxContainer = %Palette
@onready var _refusal: Timer = %Refusal
@onready var _wiring: DraggableControl = %Wiring


## Returns [param of] as a hue, a saturation and a light, each from 0 to 1.
static func to_hsl(of: Color) -> Vector3:
	var most: float = maxf(of.r, maxf(of.g, of.b))
	var least: float = minf(of.r, minf(of.g, of.b))
	var light: float = (most + least) / 2.0
	var spread: float = most - least
	if is_zero_approx(spread):
		return Vector3(0.0, 0.0, light)
	var saturation: float = spread / (1.0 - absf(2.0 * light - 1.0))
	return Vector3(of.h, clampf(saturation, 0.0, 1.0), light)


## Returns the colour of [param hue], [param saturation] and [param light], each from 0
## to 1.
static func from_hsl(hue: float, saturation: float, light: float) -> Color:
	var spread: float = (1.0 - absf(2.0 * light - 1.0)) * saturation
	var most: float = light + spread / 2.0
	if most <= 0.0:
		return Color.BLACK
	return Color.from_hsv(hue, spread / most, most)


func _ready() -> void:
	for slider: UiSlider in [_hue_slider, _saturation_slider, _light_slider]:
		slider.drag_started.connect(_on_slider_drag_started)
		slider.value_changed.connect(_on_slider_value_changed.unbind(1))
		slider.drag_ended.connect(_on_slider_drag_ended)
	_code.submitted.connect(_on_code_submitted)
	_code.max_length = CODE_LENGTH + 1
	_refusal.timeout.connect(_on_refusal_timeout)
	_read_colour()
	_build_palette()
	_show()


## Returns the colour's code as it is written: a hash and six letters.
func get_code() -> String:
	return "#" + colour.to_html(false).to_upper()


## Works out the hue, the saturation and the light of the colour. A grey keeps the hue it
## had, and black and white the saturation too.
func _read_colour() -> void:
	var parts: Vector3 = to_hsl(colour)
	_light = parts.z
	if parts.z > 0.0 and parts.z < 1.0:
		_saturation = parts.y
	if parts.y > 0.0:
		_hue = parts.x


func _show() -> void:
	if not is_node_ready():
		return
	_label.text = label
	_swatch.colour = colour
	if not _code.is_typing():
		_code.text = get_code()
	_hue_slider.value = _hue
	_saturation_slider.value = _saturation
	_light_slider.value = _light
	_hue_value.text = str(roundi(_hue * DEGREES))
	_saturation_value.text = str(roundi(_saturation * PERCENT))
	_light_value.text = str(roundi(_light * PERCENT))
	var hues: Array[Color] = []
	for stop: int in HUE_STOPS:
		hues.append(from_hsl(stop / float(HUE_STOPS - 1), PURE.x, PURE.y))
	_fill_track(_hue_slider, hues)
	_fill_track(_saturation_slider, [from_hsl(_hue, 0.0, _light), from_hsl(_hue, 1.0, _light)])
	_fill_track(_light_slider, [Color.BLACK, from_hsl(_hue, _saturation, 0.5), Color.WHITE])
	# The hue's track and knob show the hues themselves, whatever the colour's strength.
	_hue_slider.knob_fill = from_hsl(_hue, PURE.x, PURE.y)
	_saturation_slider.knob_fill = colour
	_light_slider.knob_fill = colour
	for index: int in _swatches.size():
		_swatches[index].is_picked = palette[index].is_equal_approx(colour)


## Gives the track of [param slider] the [param colours], evenly spaced, in the track it
## already has.
func _fill_track(slider: UiSlider, colours: Array[Color]) -> void:
	if slider.track == null:
		slider.track = Gradient.new()
	var offsets := PackedFloat32Array()
	for index: int in colours.size():
		offsets.append(index / float(colours.size() - 1))
	slider.track.offsets = offsets
	slider.track.colors = PackedColorArray(colours)
	slider.queue_redraw()


## Makes a swatch for each colour of the palette again.
func _build_palette() -> void:
	if not is_node_ready():
		return
	for swatch: UiColourSwatch in _swatches:
		_palette.remove_child(swatch)
		swatch.queue_free()
	_swatches.clear()
	_palette.visible = not palette.is_empty()
	for index: int in palette.size():
		var swatch: UiColourSwatch = SWATCH.instantiate()
		swatch.colour = palette[index]
		swatch.router = _wiring.router
		swatch.input_config = _wiring.input_config
		swatch.pressed.connect(_on_palette_swatch_pressed.bind(index))
		_palette.add_child(swatch)
		_swatches.append(swatch)
	_show()


func _on_slider_drag_started() -> void:
	_colour_before = colour
	drag_started.emit()


func _on_slider_value_changed() -> void:
	_hue = _hue_slider.value
	_saturation = _saturation_slider.value
	_light = _light_slider.value
	_is_from_sliders = true
	colour = from_hsl(_hue, _saturation, _light)
	_is_from_sliders = false
	colour_changed.emit(colour)


func _on_slider_drag_ended(is_kept: bool) -> void:
	if not is_kept:
		colour = _colour_before
	drag_ended.emit(is_kept)


func _on_code_submitted(typed: String) -> void:
	var letters: String = typed.strip_edges().trim_prefix("#")
	if letters.length() != CODE_LENGTH or not Color.html_is_valid(letters):
		_code.text = get_code()
		_code.is_refused = true
		_refusal.start()
		return
	var typed_colour := Color.html(letters)
	_code.text = get_code()
	if typed_colour.is_equal_approx(colour):
		return
	colour = typed_colour
	_code.text = get_code()
	colour_changed.emit(colour)


func _on_refusal_timeout() -> void:
	_code.is_refused = false


func _on_palette_swatch_pressed(index: int) -> void:
	if palette[index].is_equal_approx(colour):
		return
	colour = palette[index]
	colour_changed.emit(colour)
