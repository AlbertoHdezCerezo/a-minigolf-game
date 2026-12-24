class_name GestureGuide
extends Control
## The help button of the level game HUD and the card it opens under it, with one row for
## each gesture of the game. Its own place is the button's top right corner. A tap on the
## button opens the card and the next one closes it: the button takes its presses through
## its DraggableControl, which whoever wires the HUD gives a router. The card takes no input.
## It slides in from the right edge of the screen while the question mark turns into a cross,
## and slides back out. At rest the button
## is as quiet as the pill; under the pointer or a finger its mark and its rim light up. On a
## device that asks for less motion all of it happens at once and the pictures stand still.
## HUD-03, PLAT-07, ART-01, ARC-19.

const GLASS_SIZE: StringName = &"size"
const GLASS_BLUR: StringName = &"blur"
const GLASS_SATURATION: StringName = &"saturation"
const GLASS_TINT: StringName = &"tint"
const GLASS_RIM_COLOR: StringName = &"rim_color"
const GLASS_RIM_WIDTH: StringName = &"rim_width"
const GLASS_CORNER_RADIUS: StringName = &"corner_radius"
## The card's glass leaves the colours behind it as they are.
const PLAIN_SATURATION: float = 1.0
## How far the question mark and the cross turn as one takes the other's place.
const QUARTER_TURN: float = PI / 2.0

## The look of the HUD, the guide's included. Set by the LevelGameHud.
var config: LevelGameHudConfig:
	set(value):
		if config != null:
			config.changed.disconnect(_apply_config)
		config = value
		if config != null:
			config.changed.connect(_apply_config)
			if is_node_ready():
				_apply_config()
## Whether the card comes and goes at once and its pictures stand still. Set by the
## LevelGameHud from the device's own setting.
var reduces_motion: bool = false:
	set(value):
		reduces_motion = value
		if is_node_ready():
			_show_card_at(_presence)

## The colour the button is over, to pick its ink: unset, the darkest one.
var _background: Color
var _is_open: bool = false
## How much of the card shows: 0 away, 1 fully there.
var _presence: float = 0.0
var _reveal: Tween
var _is_hovered: bool = false
var _is_pressed: bool = false
## How lit the button is: 0 at rest, 1 under the pointer or a finger.
var _light: float = 0.0
var _lighting: Tween
## Seconds into the loop of the pictures.
var _loop_age: float = 0.0
var _rows: Array[GestureGuideRow] = []

@onready var _behind: BackBufferCopy = %Behind
@onready var _button: Control = %Button
@onready var _button_glass: ColorRect = %ButtonGlass
@onready var _help: TextureRect = %Help
@onready var _close: TextureRect = %Close
@onready var _press: DraggableControl = %Press
@onready var _card: Control = %Card
@onready var _card_glass: ColorRect = %CardGlass
@onready var _row_box: Control = %Rows


func _ready() -> void:
	for row: Node in _row_box.get_children():
		if row is GestureGuideRow:
			_rows.append(row as GestureGuideRow)
	# The card is in no container, so nothing else fits it to its rows.
	_card.minimum_size_changed.connect(_card.reset_size)
	_card.resized.connect(_place_card)
	_card_glass.resized.connect(_on_glass_resized)
	_button_glass.resized.connect(_on_glass_resized)
	item_rect_changed.connect(_copy_behind_the_glass)
	get_viewport().size_changed.connect(_copy_behind_the_glass)
	_press.drag_started.connect(_on_press_drag_started)
	_press.drag_ended.connect(_on_press_drag_ended)
	_press.drag_cancelled.connect(_on_press_drag_cancelled)
	# The pointer is over the button: the control passes its events on, so the router still
	# gets the press.
	_button.mouse_entered.connect(_on_button_hovered.bind(true))
	_button.mouse_exited.connect(_on_button_hovered.bind(false))
	if config == null:
		config = LevelGameHudConfig.new()
	_apply_config()
	_on_glass_resized()
	_place_card()


func _process(delta: float) -> void:
	_loop_age = fmod(_loop_age + delta, config.guide_loop_time)
	for row: GestureGuideRow in _rows:
		row.show_phase(_loop_age / config.guide_loop_time)


## Picks the button's ink for [param background]: light on a dark one, dark on a light one.
func use_ink_for(background: Color) -> void:
	_background = background
	_apply_ink()


func _on_button_hovered(is_hovered: bool) -> void:
	_is_hovered = is_hovered
	_light_button()


func _on_press_drag_started(_drag: DragData) -> void:
	_is_pressed = true
	_light_button()


func _on_press_drag_cancelled(_drag: DragData) -> void:
	_is_pressed = false
	_light_button()


## Opens the card, or closes it, when the finger lifts on the button.
func _on_press_drag_ended(drag: DragData) -> void:
	_is_pressed = false
	_light_button()
	# A finger that slid off the button before lifting changed its mind.
	if not _press.is_over(drag.position):
		return
	_is_open = not _is_open
	if _is_open:
		_loop_age = 0.0
	_reveal_card()


## Slides the card in, slowing down as it arrives, or back out, gathering speed as it
## leaves, from wherever it was left.
func _reveal_card() -> void:
	if _reveal:
		_reveal.kill()
	var presence: float = 1.0 if _is_open else 0.0
	if config.guide_reveal_time <= 0.0 or reduces_motion:
		_show_card_at(presence)
		return
	var ease_type: Tween.EaseType = Tween.EASE_OUT if _is_open else Tween.EASE_IN
	_reveal = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(ease_type)
	_reveal.tween_method(_show_card_at, _presence, presence, config.guide_reveal_time)


## Lights the button up under the pointer or a finger, or lets it rest, from wherever it was
## left.
func _light_button() -> void:
	if _lighting:
		_lighting.kill()
	var light: float = 1.0 if _is_hovered or _is_pressed else 0.0
	if config.guide_light_time <= 0.0 or reduces_motion:
		_show_button_at(light)
		return
	_lighting = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lighting.tween_method(_show_button_at, _light, light, config.guide_light_time)


## Shows the button [param light] of its way from rest, 0, to lit, 1: its mark and its rim
## go from the pill's quiet ink to the solid one.
func _show_button_at(light: float) -> void:
	_light = light
	var ink: Color = config.ink_on(_background)
	var mark: Color = Color(ink, lerpf(config.guide_button_opacity, 1.0, light))
	_help.self_modulate = mark
	_close.self_modulate = mark
	(_button_glass.material as ShaderMaterial).set_shader_parameter(
		GLASS_RIM_COLOR, Color(ink, lerpf(config.rim_opacity, 1.0, light))
	)


## Shows [param presence] of the card: 0 is away, past the right edge of the screen, and
## hides it, so nothing is copied for its glass and its pictures stop; 1 is in its place
## under the button. The same value turns the question mark into the cross.
func _show_card_at(presence: float) -> void:
	_presence = presence
	var was_shown: bool = _card.visible
	_card.visible = presence > 0.0
	var off_screen: float = get_viewport_rect().size.x - global_position.x
	_card.position = Vector2(
		lerpf(off_screen, -_card.size.x, presence), _button.size.y + config.guide_gap
	)
	_help.modulate.a = 1.0 - presence
	_help.rotation = presence * QUARTER_TURN
	_close.modulate.a = presence
	_close.rotation = (presence - 1.0) * QUARTER_TURN
	var is_moving: bool = _card.visible and not reduces_motion
	set_process(is_moving)
	if not is_moving:
		for row: GestureGuideRow in _rows:
			row.show_still()
	if _card.visible != was_shown:
		_copy_behind_the_glass()


## Puts the card where its presence says: fully there, it is under the button, their right
## edges together.
func _place_card() -> void:
	_show_card_at(_presence)
	_copy_behind_the_glass()


func _apply_config() -> void:
	var button_glass: ShaderMaterial = _button_glass.material
	button_glass.set_shader_parameter(GLASS_BLUR, config.blur)
	button_glass.set_shader_parameter(GLASS_SATURATION, config.saturation)
	button_glass.set_shader_parameter(GLASS_RIM_WIDTH, config.rim_width)
	var card_glass: ShaderMaterial = _card_glass.material
	card_glass.set_shader_parameter(GLASS_BLUR, config.blur)
	card_glass.set_shader_parameter(GLASS_SATURATION, PLAIN_SATURATION)
	card_glass.set_shader_parameter(GLASS_RIM_WIDTH, config.rim_width)
	card_glass.set_shader_parameter(GLASS_TINT, config.guide_tint)
	card_glass.set_shader_parameter(GLASS_RIM_COLOR, config.guide_rim)
	card_glass.set_shader_parameter(GLASS_CORNER_RADIUS, config.guide_corner_radius)
	for row: GestureGuideRow in _rows:
		row.use_look(config.guide_ink, config.guide_divider_opacity, config.guide_text_size)
	_apply_ink()
	_show_card_at(1.0 if _is_open else 0.0)


func _apply_ink() -> void:
	var button_glass: ShaderMaterial = _button_glass.material
	button_glass.set_shader_parameter(GLASS_TINT, config.tint_on(_background))
	_show_button_at(_light)


func _on_glass_resized() -> void:
	(_button_glass.material as ShaderMaterial).set_shader_parameter(GLASS_SIZE, _button_glass.size)
	(_card_glass.material as ShaderMaterial).set_shader_parameter(GLASS_SIZE, _card_glass.size)
	_copy_behind_the_glass()


## Copies the screen around the button for its glass, and while the card shows, around its
## whole way in from the right edge of the screen too: one copy serves the two, and it is
## placed once, not on every frame of the slide. The rect is given in the screen's own
## pixels, as the LevelGameHud gives the pill's.
func _copy_behind_the_glass() -> void:
	var around: Rect2 = _button_glass.get_global_rect()
	if _card.visible:
		var in_place: Vector2 = global_position
		in_place += Vector2(-_card.size.x, _button.size.y + config.guide_gap)
		var way_in: float = get_viewport_rect().size.x - in_place.x
		around = around.merge(Rect2(in_place, Vector2(way_in, _card.size.y)))
	_behind.rect = get_viewport_transform() * around.grow(config.get_blur_reach())
