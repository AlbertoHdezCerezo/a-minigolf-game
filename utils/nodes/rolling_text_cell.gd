class_name RollingTextCell
extends Control
## One character of a RollingText, or any short text, that changes by sliding: the old text
## slides up and fades out, then the new one slides in from below and fades in. Each digit
## takes the width of the widest digit, so a counter does not shake as it counts, and the
## slide is clipped to the node's own box. Its font is the theme's. It shows text once it is
## in the tree.

## Every digit, to find the widest one.
const DIGITS: String = "0123456789"

## How far the texts slide, as a share of the box's height.
const TRAVEL: float = 0.55
## The share of the time the old text takes to leave; the new one arrives in the rest, so
## the two hardly overlap.
const LEAVE_SHARE: float = 0.45

## Time a change takes.
@export_range(0.0, 2.0, 0.01, "suffix:s") var slide_time: float = 0.5

## The text shown.
var text: String:
	get:
		return _text

var _text: String = ""
var _tween: Tween

@onready var _current: Label = %Current
@onready var _leaving: Label = %Leaving


## Returns the width [param characters] take in [param font] at [param font_size]: the widest
## digit's for each digit, and its own for any other character.
static func width_of(characters: String, font: Font, font_size: int) -> float:
	var digit_width: float = 0.0
	for digit: String in DIGITS:
		digit_width = maxf(digit_width, _plain_width_of(digit, font, font_size))
	digit_width = ceilf(digit_width)
	var width: float = 0.0
	for character: String in characters:
		if DIGITS.contains(character):
			width += digit_width
		else:
			width += ceilf(_plain_width_of(character, font, font_size))
	return width


static func _plain_width_of(characters: String, font: Font, font_size: int) -> float:
	return font.get_string_size(characters, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _ready() -> void:
	_fit()
	_fill()
	_settle()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_THEME_CHANGED:
			_fit()
		NOTIFICATION_RESIZED:
			_fill()
		_:
			pass


## Shows [param new_text] in place of the text shown: with the slide, or at once when
## [param is_animated] is off.
func show_text(new_text: String, is_animated: bool = true) -> void:
	if new_text == _text:
		return
	var old_text: String = _text
	_text = new_text
	if _tween:
		_tween.kill()
	_current.text = new_text
	_fit()
	if not is_animated or slide_time <= 0.0:
		_settle()
		return
	_slide(old_text)


## Slides [param old_text] out and the text shown in.
func _slide(old_text: String) -> void:
	var distance: float = custom_minimum_size.y * TRAVEL
	var leave_time: float = slide_time * LEAVE_SHARE
	var arrive_time: float = slide_time - leave_time
	_leaving.text = old_text
	_leaving.position.y = 0.0
	_leaving.modulate.a = 1.0
	_current.position.y = distance
	_current.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	(
		_tween
		. tween_property(_leaving, ^"position:y", -distance, leave_time)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)
	_tween.tween_property(_leaving, ^"modulate:a", 0.0, leave_time)
	(
		_tween
		. tween_property(_current, ^"position:y", 0.0, arrive_time)
		. set_delay(leave_time)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_property(_current, ^"modulate:a", 1.0, arrive_time).set_delay(leave_time)


## Gives both texts the size of the box. They are moved by hand, so no anchor sizes them.
func _fill() -> void:
	_current.size = size
	_leaving.size = size


## Puts the text shown in place, with nothing left of the old one.
func _settle() -> void:
	_leaving.text = ""
	_leaving.modulate.a = 0.0
	_current.position.y = 0.0
	_current.modulate.a = 1.0


## Sizes the box for the text shown.
func _fit() -> void:
	var font: Font = _current.get_theme_font(&"font")
	var font_size: int = _current.get_theme_font_size(&"font_size")
	custom_minimum_size = Vector2(
		width_of(_text, font, font_size), ceilf(font.get_height(font_size))
	)
