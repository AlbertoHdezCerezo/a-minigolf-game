class_name UiTooltip
extends UiPopup
## The name of what the pointer rests on, and the key that does the same. One serves every
## pressable it is given. It opens a moment after the pointer comes over one that has a
## hint, beside it and inside the screen, and closes when the pointer leaves or a press
## begins. A finger never opens it. ARC-21, PLAT-11.

## How long the pointer rests before it opens.
@export_range(0.0, 3.0, 0.05, "suffix:s") var delay: float = 0.5
## The space between it and what it names.
@export_range(0, 24, 1, "suffix:px") var gap: int = 6

var _named: UiPressable

@onready var _label: Label = %Text
@onready var _key: UiKeyHint = %Key
@onready var _delay: Timer = %Delay


## Has [param tooltip] name every pressable under [param root], for whoever wires a UI.
static func connect_all_in(root: Node, tooltip: UiTooltip) -> void:
	for node: Node in root.find_children("*", "UiPressable", true, false):
		tooltip.follow(node as UiPressable)


func _ready() -> void:
	super()
	visible = false
	_delay.timeout.connect(_open)


## Names [param pressable] when the pointer rests on it.
func follow(pressable: UiPressable) -> void:
	if not pressable.hovered.is_connected(_on_pressable_hovered):
		pressable.hovered.connect(_on_pressable_hovered.bind(pressable))
		pressable.held.connect(_on_pressable_held)
		pressable.tree_exiting.connect(_on_pressable_tree_exiting.bind(pressable))


## Returns what it names now, or null while it is closed.
func get_named() -> UiPressable:
	return _named if visible else null


func _show() -> void:
	super()
	if not is_node_ready():
		return
	var inverse: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_INVERSE)
	_label.add_theme_color_override(UiThemeConfig.FONT_COLOR, inverse)


func _open() -> void:
	if _named == null or _named.hint.is_empty():
		return
	_label.text = _named.hint
	_key.key = _named.hint_key
	visible = true
	reset_size()
	var screen: Vector2 = get_viewport_rect().size
	var named: Rect2 = _named.get_global_rect()
	var at := Vector2(named.get_center().x - size.x / 2.0, named.end.y + gap)
	if at.y + size.y > screen.y:
		at.y = named.position.y - gap - size.y
	at.x = clampf(at.x, 0.0, maxf(screen.x - size.x, 0.0))
	global_position = at


func _close() -> void:
	_delay.stop()
	visible = false


func _on_pressable_hovered(is_hovered: bool, pressable: UiPressable) -> void:
	if is_hovered:
		_named = pressable
		_delay.start(maxf(delay, 0.001))
	elif pressable == _named:
		_named = null
		_close()


func _on_pressable_held(_is_held: bool) -> void:
	_close()


func _on_pressable_tree_exiting(pressable: UiPressable) -> void:
	if pressable == _named:
		_named = null
		_close()
