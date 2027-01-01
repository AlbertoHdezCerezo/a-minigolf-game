class_name LevelGameHud
extends UiRoot
## The HUD of a level being played, and the root of its UI: what is under it is drawn with
## the UI theme, over the sky of the level, and with the player's settings, which it makes at
## their defaults when it is given none. It has a small glass pill in the top left corner,
## inside the safe area, with the shots taken and the time of the hole. It shows what it is told and
## takes no input, but for its two buttons. While the view is zoomed in, the zoom shows right
## of the pill, on a small glass of its own, after an icon. The help button, in the top right
## corner, opens the gesture guide, and takes its presses itself. The pause button, left of it, only
## says that it was pressed.
## Its ink follows the background it is over, so it reads on a dark sky and on a light one.
## The pill's digits change at once, without sliding, and the zoom comes and goes without
## fading, when the player's device asks for less motion.
## In a level with limits the pill shows what is left of each of them instead, and nothing else.
## As the menu gives way to the level it comes in from the top of the screen.
## FLOW-05, RULE-07, HUD-01, HUD-02, HUD-03, HUD-04, PLAT-07, PLAT-11, ART-01, ARC-19, ARC-20,
## FLOW-08.

## The pause button was pressed (HUD-04).
signal pause_pressed

const HOLED_ICON: Texture2D = preload("res://scenes/core/play/level_game_hud/icons/holed.svg")
const GLASS_SIZE: StringName = &"size"
const GLASS_BLUR: StringName = &"blur"
const GLASS_SATURATION: StringName = &"saturation"
const GLASS_TINT: StringName = &"tint"
const GLASS_RIM_COLOR: StringName = &"rim_color"
const GLASS_RIM_WIDTH: StringName = &"rim_width"
const GLASS_OPACITY: StringName = &"opacity"
## What the zoom is written with after its number.
const PERCENT_SIGN: String = "%"
## The zoom at the whole hole, which is not shown.
const WHOLE_HOLE_PERCENT: int = 100

const LIMIT_READOUT: PackedScene = preload(
	"res://scenes/core/play/level_game_hud/limit_readout/limit_readout.tscn"
)

## The look of the HUD.
@export var config: LevelGameHudConfig

## The ink that reads over the sky of the level.
var ink: Color:
	get:
		return config.ink_on(background)
## How much of the HUD shows: 0 away, 1 in its place.
var presence: float:
	get:
		return _presence

var _shots: int = 0
var _is_holed: bool = false
## One for each limit of the level, in the order the level has them.
var _limit_readouts: Array[LimitReadout] = []
var _is_zoom_shown: bool = false
## How much of the zoom shows: 0 away, 1 fully there.
var _zoom_presence: float = 0.0
var _zoom_fade: Tween
var _presence: float = 1.0
## The part of the screen free to draw on, asked for only when the screen changes.
var _safe_area: Rect2

@onready var _pill: Control = %Pill
@onready var _behind: BackBufferCopy = %Behind
@onready var _glass: ColorRect = %Glass
@onready var _shot_icon: TextureRect = %ShotIcon
@onready var _shots_text: RollingText = %Shots
@onready var _divider: ColorRect = %Divider
@onready var _limits: Control = %Limits
@onready var _clock_icon: TextureRect = %ClockIcon
@onready var _time_text: RollingText = %Time
@onready var _readout: Control = %ZoomReadout
@onready var _zoom_behind: BackBufferCopy = %ZoomBehind
@onready var _zoom_glass: ColorRect = %ZoomGlass
@onready var _zoom_row: Control = %ZoomRow
@onready var _zoom_text: RollingText = %Zoom
@onready var _guide: GestureGuide = %GestureGuide
@onready var _pause: UiIconButton = %Pause
@onready var _shot_texture: Texture2D = _shot_icon.texture


func _ready() -> void:
	if settings == null:
		# Until the game has a settings screen, each HUD makes its own. Given them, it
		# builds its theme.
		settings = _make_settings()
	else:
		super()
	_guide.config = config
	_pause.pressed.connect(pause_pressed.emit)
	config.changed.connect(_apply_config)
	get_viewport().size_changed.connect(_place_on_screen)
	# The pill is in no container, so nothing else shrinks it when it loses a digit.
	_pill.minimum_size_changed.connect(_pill.reset_size)
	_glass.resized.connect(_on_glass_resized)
	_zoom_glass.resized.connect(_on_glass_resized)
	_pill.resized.connect(_place_zoom)
	_readout.resized.connect(_place_zoom)
	_zoom_text.show_text(_zoom_label(WHOLE_HOLE_PERCENT), false)
	_shots_text.show_text(str(_shots), false)
	_time_text.show_text(ClockText.of(0), false)
	_apply_config()
	_on_glass_resized()


## The device's setting lies outside the game: back from there, the theme follows it too.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and settings != null:
		_ask_for_motion(settings)


func _build() -> void:
	super()
	if ui_theme == null or ui_theme.card == null or theme == null:
		return
	# A card with its own colours is the same over every sky, so its rows take the inks
	# for its colour, not for the sky.
	var card: UiSurfaceConfig = ui_theme.card
	_guide.card_theme = theme_over(card.own_background) if card.has_own_colours else theme


## Shows [param shots] as the shots taken. With none taken, the time is shown waiting.
func show_shots(shots: int) -> void:
	_shots = shots
	_shots_text.show_text(str(shots), not Settings.reduces_motion())
	_apply_ink()


## Shows [param seconds] as the time of the hole.
func show_time(seconds: int) -> void:
	_time_text.show_text(ClockText.of(seconds), not Settings.reduces_motion())


## Shows the hole as holed, with a mark in place of the shot icon, or as still in play.
func show_holed(is_holed: bool) -> void:
	_is_holed = is_holed
	_shot_icon.texture = HOLED_ICON if is_holed else _shot_texture
	for readout: LimitReadout in _limit_readouts:
		readout.show_holed(is_holed, readout == _limit_readouts[0])
	_apply_ink()


## Shows [param constraints] in place of the shots and the time, as they stand in [param state].
## Without any, the shots and the time are back (HUD-01).
func show_limits(constraints: Array[GameConstraint], state: LevelGameState) -> void:
	for readout: LimitReadout in _limit_readouts:
		_limits.remove_child(readout)
		readout.queue_free()
	_limit_readouts.clear()
	for constraint: GameConstraint in constraints:
		var readout: LimitReadout = LIMIT_READOUT.instantiate()
		readout.config = config
		readout.has_divider = not _limit_readouts.is_empty()
		_limits.add_child(readout)
		_limit_readouts.append(readout)
		readout.show_limit(constraint, state)
	var has_limits: bool = not constraints.is_empty()
	_limits.visible = has_limits
	for item: Control in [_shot_icon, _shots_text, _divider, _clock_icon, _time_text]:
		item.visible = not has_limits
	_apply_ink()


## Shows how the limits stand in [param state].
func update_limits(state: LevelGameState) -> void:
	for readout: LimitReadout in _limit_readouts:
		readout.update(state)


## Shows [param zoom] as a percentage right of the pill, where 1 is the whole hole. Its
## number changes at once: a pinch changes it faster than a digit slides. At the whole hole
## the zoom fades away (HUD-02).
func show_zoom(zoom: float) -> void:
	var percent: int = config.zoom_percent(zoom)
	var is_zoomed: bool = percent > WHOLE_HOLE_PERCENT
	# Faded out, the number stays as it was: it does not change down to 100 on its way out.
	if is_zoomed:
		_zoom_text.show_text(_zoom_label(percent), false)
	if is_zoomed != _is_zoom_shown:
		_is_zoom_shown = is_zoomed
		_fade_zoom()


## Closes the gesture guide, for a player who is no longer playing (FLOW-08).
func close_guide() -> void:
	_guide.close()


## Shows [param share] of the HUD: 0 is away, over the top of the screen, and 1 is in its
## place. With less motion it fades where it is (FLOW-08).
func show_presence(share: float) -> void:
	if share == _presence:
		return
	_presence = share
	visible = share > 0.0
	var solid: float = clampf(
		remap(share, config.enter_fade.x, config.enter_fade.y, 0.0, 1.0), 0.0, 1.0
	)
	_pill.modulate.a = solid
	(_glass.material as ShaderMaterial).set_shader_parameter(GLASS_OPACITY, solid)
	_guide.show_button(solid)
	_pause.opacity = solid
	_pause.modulate.a = solid
	place_in(_safe_area)


## Picks the ink that reads over [param background]: light on a dark one, dark on a light one.
func use_ink_for(new_background: Color) -> void:
	background = new_background
	_apply_ink()


## Puts the pill in the top left corner of [param safe_area], given in viewport pixels, and
## the help button in its top right corner, level with the pill, with the pause button beside it.
func place_in(safe_area: Rect2) -> void:
	_safe_area = safe_area
	var top: float = maxf(safe_area.position.y + config.safe_area_gap, config.margin)
	if not Settings.reduces_motion():
		top -= (1.0 - _presence) * config.enter_from
	_pill.position = Vector2(safe_area.position.x + config.margin, top)
	_guide.position = Vector2(safe_area.end.x - config.margin, _pill.position.y)
	var beside: float = _guide.get_button_width() + config.button_gap + _pause.size.x
	_pause.position = _guide.position - Vector2(beside, 0.0)
	_place_zoom()


## Puts the zoom right of the pill, level with its middle.
func _place_zoom() -> void:
	_readout.position = Vector2(
		_pill.position.x + _pill.size.x + config.zoom_gap,
		_pill.position.y + (_pill.size.y - _readout.size.y) / 2.0
	)
	_copy_behind_the_glass()


func _zoom_label(percent: int) -> String:
	return str(percent) + PERCENT_SIGN


## Fades the zoom in or out, from wherever an earlier fade left it.
func _fade_zoom() -> void:
	if _zoom_fade:
		_zoom_fade.kill()
	var share: float = 1.0 if _is_zoom_shown else 0.0
	if (
		config.zoom_fade_time <= 0.0
		or Settings.reduces_motion()
		or is_equal_approx(share, _zoom_presence)
	):
		_show_zoom_at(share)
		return
	_zoom_fade = create_tween()
	_zoom_fade.tween_method(_show_zoom_at, _zoom_presence, share, config.zoom_fade_time)


## Shows [param presence] of the zoom: 0 is away, and takes it off the screen, so its glass
## copies nothing; 1 is fully there.
func _show_zoom_at(presence: float) -> void:
	_zoom_presence = presence
	_readout.visible = presence > 0.0
	_readout.modulate.a = presence
	# The glass draws what is behind it, whatever its node is tinted with.
	(_zoom_glass.material as ShaderMaterial).set_shader_parameter(GLASS_OPACITY, presence)


## Returns the default settings, with less motion when the device asks for it: digits then
## change at once, the zoom comes and goes without fading, and the gesture guide comes at
## once with its pictures still.
func _make_settings() -> UiSettings:
	var made := UiSettings.new()
	_ask_for_motion(made)
	return made


## Gives [param to] what the game's own settings say of motion. Each change builds the theme again.
func _ask_for_motion(to: UiSettings) -> void:
	if to.reduces_motion != Settings.reduces_motion():
		to.reduces_motion = Settings.reduces_motion()


func _place_on_screen() -> void:
	place_in(DeviceScreen.of(get_viewport()).safe_area)


func _apply_config() -> void:
	for glass: ShaderMaterial in [_glass.material, _zoom_glass.material]:
		glass.set_shader_parameter(GLASS_BLUR, config.blur)
		glass.set_shader_parameter(GLASS_SATURATION, config.saturation)
		glass.set_shader_parameter(GLASS_RIM_WIDTH, config.rim_width)
	_shots_text.slide_time = config.slide_time
	_time_text.slide_time = config.slide_time
	_fade_zoom()
	_apply_ink()
	_place_on_screen()


func _apply_ink() -> void:
	for glass: ShaderMaterial in [_glass.material, _zoom_glass.material]:
		glass.set_shader_parameter(GLASS_TINT, config.tint_on(background))
		glass.set_shader_parameter(GLASS_RIM_COLOR, Color(ink, config.rim_opacity))
	_shot_icon.modulate = config.accent_on(background) if _is_holed else ink
	_shots_text.modulate = ink
	_divider.color = Color(ink, config.divider_opacity)
	for readout: LimitReadout in _limit_readouts:
		readout.show_ink(ink, config.accent_on(background))
	_clock_icon.modulate = Color(ink, config.clock_opacity)
	_time_text.modulate = Color(ink, config.waiting_time_opacity if _shots == 0 else 1.0)
	_zoom_row.modulate = Color(ink, config.zoom_opacity)


func _on_glass_resized() -> void:
	(_glass.material as ShaderMaterial).set_shader_parameter(GLASS_SIZE, _glass.size)
	(_zoom_glass.material as ShaderMaterial).set_shader_parameter(GLASS_SIZE, _zoom_glass.size)
	_copy_behind_the_glass()


## Copies the screen for each glass around it only, not the whole screen: a full copy on
## every frame costs a phone too much. The Compatibility renderer reads the rect in the
## screen's own pixels, counted from the screen's corner, whatever the place of the node and
## the stretch of the window, so it is given that way. It is worked out when the pill or the
## zoom is placed, when a glass changes size and when the window does: whatever else moves
## or scales the HUD, such as its layer, has to call this too.
func _copy_behind_the_glass() -> void:
	var reach: float = config.get_blur_reach()
	_behind.rect = _glass.get_viewport_transform() * _glass.get_global_rect().grow(reach)
	_zoom_behind.rect = (
		_zoom_glass.get_viewport_transform() * _zoom_glass.get_global_rect().grow(reach)
	)
