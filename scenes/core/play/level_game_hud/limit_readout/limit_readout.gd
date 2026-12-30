class_name LimitReadout
extends HBoxContainer
## One limit of a level: the icon of its kind and what is left of it. As the limit gets close its
## colour eases from the ink to the accent, and back once it is far again, and the numbers of one
## that is running out swell a little, as a slow wave. It knows no kind of limit: how one reads, and
## when it is close, is the constraint's word. RULE-07, HUD-01, PLAT-11, ARC-26.

const _HOLED_ICON: Texture2D = preload("res://scenes/core/play/level_game_hud/icons/holed.svg")

## How fast the colour goes back, the pulse and the divider.
@export var config: LevelGameHudConfig
## Whether a line stands before it, to part it from the one on its left.
@export var has_divider: bool = false
## The side of its icon.
@export_range(4.0, 64.0, 0.5, "suffix:px") var icon_size: float = 14.0

## Whether its numbers change at once and never pulse.
var is_motion_reduced: bool = false

var _constraint: GameConstraint
var _ink: Color = Color.WHITE
var _accent: Color = Color.WHITE
var _is_close: bool = false
var _is_running_out: bool = false
var _is_holed: bool = false
## Whether the holed mark stands in place of its icon.
var _has_mark: bool = false
## How much of the accent there is: 0 none, 1 all of it.
var _warmth: float = 0.0
var _warming: Tween
## How far the wave of the pulse has come, from 0 to 1.
var _phase: float = 0.0

@onready var _divider: ColorRect = %Divider
@onready var _icon: TextureRect = %Icon
@onready var _text: RollingText = %Text


func _ready() -> void:
	_divider.visible = has_divider
	_icon.custom_minimum_size = Vector2.ONE * icon_size
	_text.slide_time = config.slide_time
	set_process(false)


## The pulse.
func _process(delta: float) -> void:
	_phase = fposmod(_phase + delta / config.pulse_time, 1.0)
	# As strong as the colour, so it comes and goes with it.
	_text.show_wave(config.pulse_size * _warmth, _phase, config.pulse_lag)
	# Running out already counts: the colour has yet to begin on the first frame.
	if _warmth <= 0.0 and not _is_running_out:
		set_process(false)


## Shows [param constraint] as it stands in [param state], at once.
func show_limit(constraint: GameConstraint, state: LevelGameState) -> void:
	_constraint = constraint
	_icon.texture = constraint.icon()
	_text.longest_text = constraint.longest_text()
	_text.show_text(constraint.text(state), false)
	_is_close = constraint.is_close(state)
	_is_running_out = constraint.is_running_out(state)
	_warm_to(1.0 if _is_close else 0.0)
	_set_pulse()


## Shows how the limit stands in [param state] now.
func update(state: LevelGameState) -> void:
	_text.show_text(_constraint.text(state), not is_motion_reduced)
	var is_close: bool = _constraint.is_close(state)
	if is_close == _is_close:
		return
	_is_close = is_close
	_is_running_out = _constraint.is_running_out(state)
	if _warming:
		_warming.kill()
	_warming = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var time: float = config.limit_warm_time if is_close else config.limit_cool_time
	_warming.tween_method(_warm_to, _warmth, 1.0 if is_close else 0.0, time)
	_set_pulse()


## Shows the hole as holed, or as still in play: the pulse stops, and with [param has_mark] the
## holed mark takes the place of the icon.
func show_holed(is_holed: bool, has_mark: bool) -> void:
	_is_holed = is_holed
	_has_mark = is_holed and has_mark
	_icon.texture = _HOLED_ICON if _has_mark else _constraint.icon()
	_set_pulse()
	_paint()


## Writes it in [param ink], and in [param accent] when it is close.
func show_ink(ink: Color, accent: Color) -> void:
	_ink = ink
	_accent = accent
	_paint()


func _warm_to(warmth: float) -> void:
	_warmth = warmth
	_paint()


func _paint() -> void:
	var color: Color = _ink.lerp(_accent, _warmth)
	_icon.modulate = _accent if _has_mark else color
	_text.modulate = color
	_divider.color = Color(_ink, config.divider_opacity)


## A pulse under way goes on until the colour has gone back, so it fades with it.
func _set_pulse() -> void:
	if is_motion_reduced or _is_holed:
		set_process(false)
		_text.show_wave(0.0, 0.0, 0.0)
	elif _is_running_out:
		if not is_processing():
			_phase = 0.0
		set_process(true)
