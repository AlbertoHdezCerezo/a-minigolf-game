class_name LevelGameHud
extends Control
## The HUD of a level being played: a small glass pill in the top left corner, inside the
## safe area, with the shots taken and the time of the hole. It shows what it is told and
## takes no input. Its ink follows the background it is over, so it reads on a dark sky and
## on a light one. Its digits change at once, without sliding, when the player's device asks
## for less motion. FLOW-05, HUD-01, PLAT-07, ART-01.

const HOLED_ICON: Texture2D = preload("res://scenes/core/level_game_hud/icons/holed.svg")
const SECONDS_PER_MINUTE: int = 60
const GLASS_SIZE: StringName = &"size"
const GLASS_BLUR: StringName = &"blur"
const GLASS_SATURATION: StringName = &"saturation"
const GLASS_TINT: StringName = &"tint"
const GLASS_RIM_COLOR: StringName = &"rim_color"
const GLASS_RIM_WIDTH: StringName = &"rim_width"
## How far around the pill the screen is copied for the glass, in pixels for each pixel of
## blur. The blur reads outside the pill, and the smaller copies of the screen it reads from
## are only right well inside what was copied.
const BLUR_REACH: float = 8.0

## What the device answers when it is set to reduce motion; it can also say no or not know.
const REDUCE_MOTION: int = 1

## The look of the HUD.
@export var config: LevelGameHudConfig

## Whether digits change at once, without sliding. Set from the device's own setting when the
## HUD enters the game.
var reduces_motion: bool = false

## The colour the HUD is over, to pick its ink: unset, the darkest one.
var _background: Color
var _shots: int = 0
var _is_holed: bool = false

@onready var _pill: Control = %Pill
@onready var _behind: BackBufferCopy = %Behind
@onready var _glass: ColorRect = %Glass
@onready var _shot_icon: TextureRect = %ShotIcon
@onready var _shots_text: RollingText = %Shots
@onready var _divider: ColorRect = %Divider
@onready var _clock_icon: TextureRect = %ClockIcon
@onready var _time_text: RollingText = %Time
@onready var _shot_texture: Texture2D = _shot_icon.texture


## Returns [param seconds] as minutes and seconds, such as 1:07.
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")  # Whole minutes are wanted.
	return "%d:%02d" % [seconds / SECONDS_PER_MINUTE, seconds % SECONDS_PER_MINUTE]


func _ready() -> void:
	reduces_motion = DisplayServer.accessibility_should_reduce_animation() == REDUCE_MOTION
	config.changed.connect(_apply_config)
	get_viewport().size_changed.connect(_place_on_screen)
	# The pill is in no container, so nothing else shrinks it when it loses a digit.
	_pill.minimum_size_changed.connect(_pill.reset_size)
	_glass.resized.connect(_on_glass_resized)
	_shots_text.show_text(str(_shots), false)
	_time_text.show_text(format_time(0), false)
	_apply_config()
	_on_glass_resized()


## Shows [param shots] as the shots taken. With none taken, the time is shown waiting.
func show_shots(shots: int) -> void:
	_shots = shots
	_shots_text.show_text(str(shots), not reduces_motion)
	_apply_ink()


## Shows [param seconds] as the time of the hole.
func show_time(seconds: int) -> void:
	_time_text.show_text(format_time(seconds), not reduces_motion)


## Shows the hole as holed, with a mark in place of the shot icon, or as still in play.
func show_holed(is_holed: bool) -> void:
	_is_holed = is_holed
	_shot_icon.texture = HOLED_ICON if is_holed else _shot_texture
	_apply_ink()


## Picks the ink that reads over [param background]: light on a dark one, dark on a light one.
func use_ink_for(background: Color) -> void:
	_background = background
	_apply_ink()


## Puts the pill in the top left corner of [param safe_area], given in viewport pixels.
func place_in(safe_area: Rect2) -> void:
	_pill.position = Vector2(
		safe_area.position.x + config.margin,
		maxf(safe_area.position.y + config.safe_area_gap, config.margin)
	)


func _place_on_screen() -> void:
	place_in(DeviceScreen.of(get_viewport()).safe_area)


func _apply_config() -> void:
	var glass: ShaderMaterial = _glass.material
	glass.set_shader_parameter(GLASS_BLUR, config.blur)
	glass.set_shader_parameter(GLASS_SATURATION, config.saturation)
	glass.set_shader_parameter(GLASS_RIM_WIDTH, config.rim_width)
	_shots_text.slide_time = config.slide_time
	_time_text.slide_time = config.slide_time
	_copy_behind_the_glass()
	_apply_ink()
	_place_on_screen()


func _apply_ink() -> void:
	var ink: Color = config.ink_on(_background)
	var glass: ShaderMaterial = _glass.material
	glass.set_shader_parameter(GLASS_TINT, config.tint_on(_background))
	glass.set_shader_parameter(GLASS_RIM_COLOR, Color(ink, config.rim_opacity))
	_shot_icon.modulate = config.accent_on(_background) if _is_holed else ink
	_shots_text.modulate = ink
	_divider.color = Color(ink, config.divider_opacity)
	_clock_icon.modulate = Color(ink, config.clock_opacity)
	_time_text.modulate = Color(ink, config.waiting_time_opacity if _shots == 0 else 1.0)


func _on_glass_resized() -> void:
	var glass: ShaderMaterial = _glass.material
	glass.set_shader_parameter(GLASS_SIZE, _glass.size)
	_copy_behind_the_glass()


## Copies the screen for the glass around the pill only, not the whole screen: a full copy
## on every frame costs a phone too much.
func _copy_behind_the_glass() -> void:
	var reach: float = pow(2.0, config.blur) * BLUR_REACH
	_behind.rect = Rect2(Vector2.ZERO, _glass.size).grow(reach)
