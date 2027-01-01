class_name UiThumbnail
extends UiPressable
## A picture that can be picked: a tile, a level, a biome. It is given its picture and
## never makes it. Its picture sits a little inside its box, with corners that follow its
## own, and is a little faint at rest. A large one can have its name under its picture,
## and a note under its name. Picked, it has a ring in the ink and a light fill. One that
## can be marked has a star in its corner, which shows while it is marked, filled, or
## under the pointer: a press on the star marks it, and is not a press on the picture.
## One that can be removed has a bin in that corner instead, always shown so a finger
## finds it: a press on it asks for the removal. A card can have, at the right of its
## name, a button to copy what it shows and one to delete it: a press on either asks for
## it, and is not a press on the picture. One with changes not kept yet has a dot before
## its name and its ring in the accent, never the colour alone. The ring of a card, picked
## or changed, is round its picture, not round its words. ARC-21, ARC-11.

## The player marked it, or took the mark away.
signal marked(is_marked: bool)
## The player asked to remove it from where it is listed.
signal removed
## The player asked for a copy of what it shows.
signal copy_requested
## The player asked to delete what it shows, for good: whoever listens asks first.
signal delete_requested

## Its star, and its star while it is marked: filled, with nothing round it.
const STAR: Texture2D = preload("res://lib/ui/components/icons/star.svg")
const STAR_MARKED: Texture2D = preload("res://lib/ui/components/icons/star_filled.svg")

## Its picture.
@export var picture: Texture2D:
	set(value):
		picture = value
		_show()
## Its name, written under its picture: a large one, as a preview of a biome or a level,
## has one. It is shown as it is given: a key is not translated. Without it, it is its
## picture alone.
@export var title: String = "":
	set(value):
		title = value
		_show()
## A quieter line under its name: what it is, what state it is in. With one, it is a
## card: its name and its note start at the left, under its picture.
@export var note: String = "":
	set(value):
		note = value
		_show()
## Whether it is the one picked in its list.
@export var is_picked: bool = false:
	set(value):
		is_picked = value
		is_on = value
## Whether it has a star to mark it with.
@export var can_be_marked: bool = false:
	set(value):
		can_be_marked = value
		_show()
## Whether it has a bin to remove it with, in place of a star.
@export var can_be_removed: bool = false:
	set(value):
		can_be_removed = value
		_show()
## Whether it has a button to copy what it shows, at the right of its name.
@export var can_be_copied: bool = false:
	set(value):
		can_be_copied = value
		_show()
## Whether it has a button to delete what it shows, at the right of its name.
@export var can_be_deleted: bool = false:
	set(value):
		can_be_deleted = value
		_show()
## Whether what it shows has changes not kept yet: it has a dot before its name, and its
## ring in the accent while it is not picked.
@export var is_changed: bool = false:
	set(value):
		is_changed = value
		_show()
## Whether it is marked.
@export var is_marked: bool = false:
	set(value):
		is_marked = value
		_show()

## How solid its fill, in the colour of a hover, is while it is picked.
@export_range(0.0, 1.0, 0.01) var picked_fill: float = 0.26:
	set(value):
		picked_fill = value
		_show()
## How solid its picture is at rest: it is whole when picked or under the pointer.
@export_range(0.0, 1.0, 0.01) var rest_strength: float = 0.88:
	set(value):
		rest_strength = value
		_show()

@onready var _picture: UiPicture = %Picture
@onready var _title: Label = %Title
@onready var _note: Label = %Note
@onready var _caption: Control = %Caption
@onready var _changed_dot: Control = %ChangedDot
@onready var _copy: UiIconButton = %Copy
@onready var _delete: UiIconButton = %Delete
@onready var _star: UiIconButton = %Star
@onready var _bin: UiIconButton = %Bin


func _ready() -> void:
	super()
	_star.pressed.connect(_on_star_pressed)
	_bin.pressed.connect(removed.emit)
	_copy.pressed.connect(copy_requested.emit)
	_delete.pressed.connect(delete_requested.emit)
	_changed_dot.item_rect_changed.connect(queue_redraw)
	_picture.item_rect_changed.connect(queue_redraw)
	hovered.connect(_show.unbind(1))
	_star.hovered.connect(_show.unbind(1))


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_picture.texture = picture
	_title.text = title
	_title.visible = not title.is_empty()
	# A card's name is as the words of the UI, over its quieter note; a name alone under
	# a picture is small, in the middle.
	_title.theme_type_variation = UiThemeConfig.BODY if is_card() else UiThemeConfig.CAPTION
	_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if is_card() else HORIZONTAL_ALIGNMENT_CENTER
	)
	_note.text = note
	_note.visible = not note.is_empty()
	_note.add_theme_color_override(UiThemeConfig.FONT_COLOR, _ink(UiThemeConfig.INK_QUIET))
	_title.add_theme_color_override(UiThemeConfig.FONT_COLOR, _ink(UiThemeConfig.INK_MAIN))
	_picture.self_modulate.a = 1.0 if is_on else lerpf(rest_strength, 1.0, _light.value)
	_star.icon = STAR_MARKED if is_marked else STAR
	_star.visible = (
		can_be_marked and not can_be_removed and (is_marked or _is_hovered or _star.is_lit())
	)
	_bin.visible = can_be_removed
	_copy.visible = can_be_copied
	_delete.visible = can_be_deleted
	_changed_dot.visible = is_changed
	_caption.visible = (
		_title.visible or _note.visible or can_be_copied or can_be_deleted or is_changed
	)


func _draw() -> void:
	super()
	if not is_node_ready():
		return
	var to_own: Transform2D = get_global_transform().affine_inverse()
	if _changed_dot.is_visible_in_tree():
		var dot: Rect2 = to_own * _changed_dot.get_global_rect()
		draw_circle(
			dot.get_center(), minf(dot.size.x, dot.size.y) / 2.0, _ink(UiThemeConfig.INK_ACCENT)
		)
	var ring: Color = get_ring_color()
	if not is_card() or ring.a <= 0.0:
		return
	# A card's ring is round its picture alone, where a plain one has its outline.
	var width: float = maxf(UiThemeConfig.border_width_in(self, _surface()), 1.0)
	var box: Rect2 = (to_own * _picture.get_global_rect()).grow(_picture.inset - width / 2.0)
	var radius: float = get_theme_constant(UiThemeConfig.CORNER_RADIUS, _surface())
	var points: PackedVector2Array = outline_of(box, radius - width / 2.0)
	if points.is_empty():
		return
	points.append(points[0])
	draw_polyline(points, ring, width, true)


## Whether it is a card: it has a note or a button under its picture. Picked or changed,
## a card has its ring round its picture, not round its words.
func is_card() -> bool:
	return not note.is_empty() or can_be_copied or can_be_deleted


## Returns the colour of its ring: the ink while it is picked, the accent while it has
## changes not kept, and none at rest, so the ring of the picked one stands out.
func get_ring_color() -> Color:
	var ink: Color = _ink(UiThemeConfig.INK_MAIN)
	if is_on:
		return ink
	return _ink(UiThemeConfig.INK_ACCENT) if is_changed else Color(ink, 0.0)


## A picked picture keeps its own colours: it has a light fill and a ring in the ink. A
## card has no fill of its own while picked: its ring says it.
func _background_color() -> Color:
	var hover: Color = _ink(UiThemeConfig.INK_HOVER)
	return Color(hover, picked_fill if is_on and not is_card() else hover.a * _light.value)


## A card's ring is drawn round its picture, so its box has no outline.
func _border_color() -> Color:
	var ring: Color = get_ring_color()
	return Color(ring, 0.0) if is_card() else ring


func _on_star_pressed() -> void:
	is_marked = not is_marked
	marked.emit(is_marked)
