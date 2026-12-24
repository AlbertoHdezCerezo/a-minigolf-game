class_name UiPanel
extends MarginContainer
## A container with a background behind its content: a pill, a card. Its background, border,
## corners and padding are those of its surface in the theme it is drawn with (ARC-20): the
## panel's, or the card's when its theme type variation is UiCard.
##
## It draws itself flat, or with its material when it is given one, such as a glass. The
## material is a canvas shader that is told the panel's `size`, `corner_radius`, `tint` (the
## background), `rim_color`, `rim_width` and `opacity`; what else it needs is its own. The
## panel keeps its own copy of the material it enters the tree with, so give it before. A
## material that reads the screen behind the panel needs a UiBackdrop. Outside a UiRoot it
## has no surface to read and draws a black box. ARC-21, PLAT-06.

## Where it shows on the screen may have changed: it moved, changed size, came or went.
signal shown_rect_changed

const UNIFORM_SIZE: StringName = &"size"
const UNIFORM_BACKGROUND: StringName = &"tint"
const UNIFORM_BORDER_COLOR: StringName = &"rim_color"
const UNIFORM_BORDER_WIDTH: StringName = &"rim_width"
const UNIFORM_OPACITY: StringName = &"opacity"
const UNIFORM_CORNER_RADIUS: StringName = &"corner_radius"
const MARGIN_LEFT: StringName = &"margin_left"
const MARGIN_TOP: StringName = &"margin_top"
const MARGIN_RIGHT: StringName = &"margin_right"
const MARGIN_BOTTOM: StringName = &"margin_bottom"
## How many points draw one corner of an outline.
const CORNER_POINTS: int = 16

## Whether it has its surface's padding. Off, its content reaches its edges.
@export var has_padding: bool = true:
	set(value):
		has_padding = value
		_show()
## How solid its background and border are: 0 is none, and it then shows nowhere. Its
## content fades with its own modulate.
@export_range(0.0, 1.0, 0.01) var opacity: float = 1.0:
	set(value):
		var was_there: bool = opacity > 0.0
		opacity = value
		_show()
		if was_there != (opacity > 0.0):
			shown_rect_changed.emit()

## What it is drawn with when it has no material.
var _box: StyleBoxFlat = StyleBoxFlat.new()
## The border it draws itself, when it is not a whole number of pixels wide: a style box
## only draws whole ones.
var _outline_width: float = 0.0
var _outline_color: Color = Color.TRANSPARENT


func _init() -> void:
	# A panel is looked at, not touched: what is behind it still gets the finger.
	mouse_filter = MOUSE_FILTER_IGNORE
	_box.anti_aliasing = true


func _ready() -> void:
	if material != null:
		# Its own copy: the size it tells the material is not another panel's.
		material = material.duplicate()
	# Its own moves are heard at once; a move of what it is inside, later in the same frame.
	item_rect_changed.connect(shown_rect_changed.emit)
	# Out of the tree it reads nothing, which is only true once it has left.
	tree_exited.connect(shown_rect_changed.emit)
	set_notify_transform(true)
	_show()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED, NOTIFICATION_THEME_CHANGED:
			_show()
		NOTIFICATION_TRANSFORM_CHANGED:
			# The engine says nothing of the next move until this one's place is read.
			get_global_transform()
			shown_rect_changed.emit()
		NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_ENTER_TREE:
			shown_rect_changed.emit()
		_:
			pass


func _draw() -> void:
	if material is ShaderMaterial:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
		return
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	# A panel no larger than its border has no room for a line around it.
	var has_room: bool = minf(size.x, size.y) > _outline_width
	if _outline_width <= 0.0 or _outline_color.a <= 0.0 or not has_room:
		return
	var inset: float = _outline_width / 2.0
	var corner: float = _box.corner_radius_top_left - inset
	var points: PackedVector2Array = outline_of(Rect2(Vector2.ZERO, size).grow(-inset), corner)
	if points.is_empty():
		return
	points.append(points[0])
	draw_polyline(points, _outline_color, _outline_width, true)


## Returns the points of the outline of [param box] with corners of [param radius], to
## draw as a line of any width: one point for a square corner, none for an empty box.
static func outline_of(box: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if box.size.x <= 0.0 or box.size.y <= 0.0:
		return points
	var corner: float = clampf(radius, 0.0, minf(box.size.x, box.size.y) / 2.0)
	var centres: Array[Vector2] = [
		box.position + Vector2(box.size.x - corner, corner),
		box.end - Vector2(corner, corner),
		box.position + Vector2(corner, box.size.y - corner),
		box.position + Vector2(corner, corner),
	]
	for index: int in centres.size():
		for step: int in CORNER_POINTS if corner > 0.0 else 1:
			var angle: float = (index - 1 + float(step) / (CORNER_POINTS - 1)) * PI / 2.0
			points.append(centres[index] + Vector2(cos(angle), sin(angle)) * corner)
	return points


## Returns where its background shows, in the viewport's pixels. Empty when it is hidden
## or not solid at all.
func get_shown_rect() -> Rect2:
	if not is_visible_in_tree() or opacity <= 0.0:
		return Rect2()
	return get_global_rect()


## Returns the colour of its border: its surface's, unless a panel has a say in it.
func _border_color() -> Color:
	return get_theme_color(UiThemeConfig.BORDER, _surface())


## Returns the colour of its background: its surface's, unless a panel has a say in it.
func _background_color() -> Color:
	return get_theme_color(UiThemeConfig.BACKGROUND, _surface())


## The type of the theme its surface is under.
func _surface() -> StringName:
	return UiThemeConfig.PANEL if theme_type_variation.is_empty() else theme_type_variation


## Shows its surface: pads its content, and tells its material what to draw or draws it
## itself.
func _show() -> void:
	if not is_node_ready():
		return
	var surface: StringName = _surface()
	var background: Color = _background_color()
	var border: Color = _border_color()
	var border_width: float = UiThemeConfig.border_width_in(self, surface)
	var corner_radius: int = get_theme_constant(UiThemeConfig.CORNER_RADIUS, surface)
	var side: int = get_theme_constant(UiThemeConfig.PADDING_X, surface) if has_padding else 0
	var top: int = get_theme_constant(UiThemeConfig.PADDING_Y, surface) if has_padding else 0
	_pad({MARGIN_LEFT: side, MARGIN_RIGHT: side, MARGIN_TOP: top, MARGIN_BOTTOM: top})
	var shader: ShaderMaterial = material as ShaderMaterial
	if shader != null:
		shader.set_shader_parameter(UNIFORM_SIZE, size)
		shader.set_shader_parameter(UNIFORM_BACKGROUND, background)
		shader.set_shader_parameter(UNIFORM_BORDER_COLOR, border)
		shader.set_shader_parameter(UNIFORM_BORDER_WIDTH, border_width)
		shader.set_shader_parameter(UNIFORM_CORNER_RADIUS, float(corner_radius))
		shader.set_shader_parameter(UNIFORM_OPACITY, opacity)
	else:
		_box.bg_color = Color(background, background.a * opacity)
		_box.border_color = Color(border, border.a * opacity)
		var is_whole: bool = is_equal_approx(border_width, roundf(border_width))
		_box.set_border_width_all(roundi(border_width) if is_whole else 0)
		_outline_width = 0.0 if is_whole else border_width
		_outline_color = _box.border_color
		_box.set_corner_radius_all(mini(corner_radius, floori(minf(size.x, size.y) / 2.0)))
	queue_redraw()


## Gives its content [param margins], and only when one differs: setting them says the
## theme changed, which shows the panel again.
func _pad(margins: Dictionary[StringName, int]) -> void:
	var is_padded: bool = true
	for margin: StringName in margins:
		is_padded = is_padded and get_theme_constant(margin) == margins[margin]
	if is_padded:
		return
	begin_bulk_theme_override()
	for margin: StringName in margins:
		add_theme_constant_override(margin, margins[margin])
	end_bulk_theme_override()
