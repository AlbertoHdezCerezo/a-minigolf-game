class_name GestureGuide
extends Control
## The help button of the level game HUD and the card it opens under it, with one row for
## each gesture of the game. Its own place is the button's top right corner. A tap on the
## button opens the card and the next one closes it; the button is a UiIconButton, which
## takes its presses itself. The card takes no input. It slides in from the right edge of
## the screen while the question mark turns into a cross, and slides back out. When the
## player asks for less motion all of it happens at once and the pictures stand still.
## The card is dark over every sky, so the LevelGameHud gives its rows a theme of their own.
## HUD-03, PLAT-07, ART-01, ARC-19, ARC-21.

const CLOSE_ICON: Texture2D = preload(
	"res://scenes/core/play/level_game_hud/gesture_guide/close.svg"
)

## Where the guide sits and how long its pictures loop. Set by the LevelGameHud.
var config: LevelGameHudConfig:
	set(value):
		if config != null:
			config.changed.disconnect(_place_card)
		config = value
		if config != null:
			config.changed.connect(_place_card)
			if is_node_ready():
				_place_card()
## The theme the rows of the card are drawn with: the one for the card's own background.
## Set by the LevelGameHud.
var card_theme: Theme:
	set(value):
		card_theme = value
		if is_node_ready():
			_row_box.theme = card_theme

var _is_open: bool = false
## How much of the card shows: 0 away, 1 fully there.
var _presence: float = 0.0
var _reveal: Tween
## Seconds into the loop of the pictures.
var _loop_age: float = 0.0
var _rows: Array[GestureGuideRow] = []

@onready var _help: UiIconButton = %Help
@onready var _card: UiPanel = %Card
@onready var _row_box: UiDividedList = %Rows
@onready var _help_icon: Texture2D = _help.icon


func _ready() -> void:
	for row: Node in _row_box.get_children():
		if row is GestureGuideRow:
			_rows.append(row as GestureGuideRow)
	_row_box.theme = card_theme
	# The card is in no container, so nothing else fits it to its rows.
	_card.minimum_size_changed.connect(_card.reset_size)
	_card.resized.connect(_place_card)
	_help.pressed.connect(_on_help_pressed)
	if config == null:
		config = LevelGameHudConfig.new()
	_place_card()


func _notification(what: int) -> void:
	if what != NOTIFICATION_THEME_CHANGED or not is_node_ready():
		return
	# The player may have asked for less motion: the card and its pictures follow. A card
	# on its way, with time still to take, goes on as it was.
	var is_sliding: bool = _reveal != null and _reveal.is_running()
	if not is_sliding or _reveal_time() <= 0.0:
		_reveal_card()


func _process(delta: float) -> void:
	_loop_age = fmod(_loop_age + delta, config.guide_loop_time)
	for row: GestureGuideRow in _rows:
		row.show_phase(_loop_age / config.guide_loop_time)


## Closes the card, if it is open.
func close() -> void:
	if _is_open:
		_on_help_pressed()


## Shows the help button [param solid] of the way: 0 is not at all, 1 is fully (FLOW-08).
func show_button(solid: float) -> void:
	_help.opacity = solid
	_help.modulate.a = solid


## Returns how wide the help button is.
func get_button_width() -> float:
	return _help.size.x


## Opens the card, or closes it.
func _on_help_pressed() -> void:
	_is_open = not _is_open
	if _is_open:
		_loop_age = 0.0
	_help.show_icon(CLOSE_ICON if _is_open else _help_icon)
	_reveal_card()


## The time the card takes to slide in or out: none when the player asks for less motion.
func _reveal_time() -> float:
	return UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_NORMAL)


## Slides the card in, slowing down as it arrives, or back out, gathering speed as it
## leaves, from wherever it was left.
func _reveal_card() -> void:
	if _reveal:
		_reveal.kill()
	var presence: float = 1.0 if _is_open else 0.0
	var time: float = _reveal_time()
	if time <= 0.0 or is_equal_approx(presence, _presence):
		_show_card_at(presence)
		return
	var ease_type: Tween.EaseType = Tween.EASE_OUT if _is_open else Tween.EASE_IN
	_reveal = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(ease_type)
	_reveal.tween_method(_show_card_at, _presence, presence, time)


## Shows [param presence] of the card: 0 is away, past the right edge of the screen, and
## hides it, so nothing is copied for it and its pictures stop; 1 is in its place under the
## button, their right edges together.
func _show_card_at(presence: float) -> void:
	_presence = presence
	_card.visible = presence > 0.0
	var off_screen: float = get_viewport_rect().size.x - global_position.x
	_card.position = Vector2(
		lerpf(off_screen, -_card.size.x, presence), _help.size.y + config.guide_gap
	)
	# The pictures move where the card does: with no time to slide in, they stand still.
	var is_moving: bool = _card.visible and _reveal_time() > 0.0
	set_process(is_moving)
	if not is_moving:
		for row: GestureGuideRow in _rows:
			row.show_still()


## Puts the card where its presence says.
func _place_card() -> void:
	_show_card_at(_presence)
