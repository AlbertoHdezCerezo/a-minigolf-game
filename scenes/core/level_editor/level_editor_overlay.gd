class_name LevelEditorOverlay
extends Control
## What the editor draws flat over its 3D view: the outline of the cell under the pointer,
## the block a drag covers with its size, and the outlines of cells that are marked, with a
## few words about them. It draws only; the editor's loop says where things are on the
## screen.

## Where the words about the marked cells are written.
enum NotePlace {
	## Beside the first marked cell, in the marks' colour.
	BESIDE,
	## In a small outlined chip over the first marked cell.
	CHIP,
	## In a filled bar under the phone, in the marks' colour.
	BAR,
}

const CURSOR_WIDTH: float = 2.0
const EDGE_WIDTH: float = 5.0
const MARK_WIDTH: float = 2.0
const DASH: float = 5.0
const MARK_FILL: float = 0.2
const SELECTION_FILL: float = 0.12
const SELECTION_LINES: float = 0.5
const NOTE_FONT_SIZE: int = LevelEditorLook.CONTROL_SIZE
const NOTE_OFFSET: Vector2 = Vector2(10.0, -10.0)
const CHIP_HEIGHT: float = 20.0
const CHIP_PADDING: float = 8.0
const CHIP_RISE: float = 8.0
const BAR_HEIGHT: float = 24.0
const BAR_PADDING: float = 10.0
## How far above the bottom of the screen the bar's top is.
const BAR_FROM_BOTTOM: float = 64.0
const SELECTION_NOTE_DROP: float = 16.0
const REMOVE_BADGE: float = 20.0

## The cell under the pointer, as its corners on the screen, or the edge under it as its two
## ends, or empty for none.
var cursor: PackedVector2Array:
	set(value):
		cursor = value
		queue_redraw()

var _marks: Array[PackedVector2Array] = []
var _mark_color: Color = Color.WHITE
var _note: String = ""
var _note_place: NotePlace = NotePlace.BESIDE
var _selection: PackedVector2Array = PackedVector2Array()
var _selection_lines: PackedVector2Array = PackedVector2Array()
var _selection_note: String = ""
var _is_selection_removing: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Marks cells, each given as its corners on the screen, with dashed outlines in
## [param color], and writes [param note] about them at [param place].
func show_marks(
	outlines: Array[PackedVector2Array],
	color: Color,
	note: String = "",
	place: NotePlace = NotePlace.BESIDE
) -> void:
	_marks = outlines
	_mark_color = color
	_note = note
	_note_place = place
	queue_redraw()


## Shows the block a drag covers: [param corners] on the screen, the [param lines] between
## its cells as pairs of points, and [param note] under its nearest corner. A block that is
## removed is drawn in red. No corners shows none.
func show_selection(
	corners: PackedVector2Array,
	lines: PackedVector2Array = PackedVector2Array(),
	note: String = "",
	is_removing: bool = false
) -> void:
	_selection = corners
	_selection_lines = lines
	_selection_note = note
	_is_selection_removing = is_removing
	queue_redraw()


func get_marks() -> Array[PackedVector2Array]:
	return _marks


func get_note() -> String:
	return _note


func get_note_place() -> NotePlace:
	return _note_place


func get_selection() -> PackedVector2Array:
	return _selection


func get_selection_note() -> String:
	return _selection_note


func _draw() -> void:
	var ink: Color = LevelEditorLook.ink_of(self)
	_draw_marks(ink)
	_draw_selection(ink)
	if cursor.size() == 2:
		draw_line(cursor[0], cursor[1], ink, EDGE_WIDTH, true)
	elif cursor.size() > 2:
		var closed: PackedVector2Array = cursor.duplicate()
		closed.append(cursor[0])
		draw_polyline(closed, ink, CURSOR_WIDTH, true)


func _draw_marks(ink: Color) -> void:
	for outline: PackedVector2Array in _marks:
		if _note_place != NotePlace.CHIP:
			draw_colored_polygon(outline, Color(_mark_color, MARK_FILL))
		_draw_dashed(outline, _mark_color)
	if _marks.is_empty() or _note.is_empty():
		return
	match _note_place:
		NotePlace.BESIDE:
			_write(_marks[0][0] + NOTE_OFFSET, _note, _mark_color, NOTE_FONT_SIZE)
		NotePlace.CHIP:
			var top: Vector2 = _marks[0][0]
			for corner: Vector2 in _marks[0]:
				if corner.y < top.y:
					top = corner
			var middle: Vector2 = top - Vector2(0.0, CHIP_RISE + CHIP_HEIGHT * 0.5)
			_draw_tag(middle, CHIP_HEIGHT, CHIP_PADDING, LevelEditorLook.surface_of(self), ink)
		NotePlace.BAR:
			var middle := Vector2(size.x * 0.5, size.y - BAR_FROM_BOTTOM + BAR_HEIGHT * 0.5)
			_draw_tag(middle, BAR_HEIGHT, BAR_PADDING, _mark_color, Color.WHITE, false)


func _draw_selection(ink: Color) -> void:
	if _selection.size() < 3:
		return
	var color: Color = LevelEditorLook.REMOVE if _is_selection_removing else ink
	draw_colored_polygon(_selection, Color(color, SELECTION_FILL))
	for index: int in range(0, _selection_lines.size() - 1, 2):
		draw_line(
			_selection_lines[index],
			_selection_lines[index + 1],
			Color(color, SELECTION_LINES),
			1.0,
			true
		)
	if _is_selection_removing:
		_draw_dashed(_selection, color)
	else:
		var closed: PackedVector2Array = _selection.duplicate()
		closed.append(_selection[0])
		draw_polyline(closed, color, MARK_WIDTH, true)
	if _selection_note.is_empty():
		return
	var lowest: Vector2 = _selection[0]
	for corner: Vector2 in _selection:
		if corner.y > lowest.y:
			lowest = corner
	var font: Font = LevelEditorLook.font()
	var width: float = font.get_string_size(_selection_note, 0, -1.0, NOTE_FONT_SIZE).x
	var left: float = lowest.x - width * 0.5
	if _is_selection_removing:
		var badge := Vector2(left - REMOVE_BADGE * 0.5 - 5.0, lowest.y + SELECTION_NOTE_DROP)
		draw_circle(badge, REMOVE_BADGE * 0.5, LevelEditorLook.REMOVE, true, -1.0, true)
		draw_texture_rect(
			LevelEditorIcons.texture(LevelEditorIcons.ERASE),
			Rect2(badge - Vector2.ONE * 6.0, Vector2.ONE * 12.0),
			false
		)
	_write(Vector2(left, lowest.y + SELECTION_NOTE_DROP + 4.0), _selection_note, ink, 12)


## Draws the note in a rounded tag [param height] high round [param middle]: filled with
## [param fill], its words in [param color], outlined in it too when asked.
func _draw_tag(
	middle: Vector2,
	height: float,
	padding: float,
	fill: Color,
	color: Color,
	is_outlined: bool = true
) -> void:
	var font: Font = LevelEditorLook.font()
	var font_size: int = LevelEditorLook.CHIP_SIZE if is_outlined else LevelEditorLook.NOTE_SIZE
	var width: float = font.get_string_size(_note, 0, -1.0, font_size).x + padding * 2.0
	var box := Rect2(middle - Vector2(width, height) * 0.5, Vector2(width, height))
	var shape := StyleBoxFlat.new()
	shape.bg_color = fill
	shape.set_corner_radius_all(roundi(height * 0.5))
	shape.anti_aliasing = true
	draw_style_box(shape, box)
	if is_outlined:
		var inside: Rect2 = box.grow(-LevelEditorLook.OUTLINE * 0.5)
		var points: PackedVector2Array = LevelEditorButton.rounded_outline(
			inside, inside.size.y * 0.5
		)
		points.append(points[0])
		draw_polyline(points, color, LevelEditorLook.OUTLINE, true)
	var baseline: float = (
		middle.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	)
	draw_string(
		font,
		Vector2(box.position.x + padding, baseline),
		_note,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		color
	)


func _draw_dashed(outline: PackedVector2Array, color: Color) -> void:
	for index: int in outline.size():
		var next: Vector2 = outline[(index + 1) % outline.size()]
		draw_dashed_line(outline[index], next, color, MARK_WIDTH, DASH, true, true)


func _write(at: Vector2, text: String, color: Color, font_size: int) -> void:
	draw_string(LevelEditorLook.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
