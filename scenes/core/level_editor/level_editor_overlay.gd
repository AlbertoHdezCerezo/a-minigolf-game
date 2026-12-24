class_name LevelEditorOverlay
extends Control
## What the editor draws flat over its 3D view: the outline of the cell under the pointer,
## the block a drag covers with its size, the outlines of cells that are marked, with a
## few words about them, and a tool's guides: edges and outlines. It draws only; the
## editor's loop says where things are on the screen.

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
const GUIDE_WIDTH: float = 4.0
const GUIDE_OPACITY: float = 0.45
const STRONG_GUIDE_WIDTH: float = 7.0
const AREA_FILL: float = 0.38
const FAINT_AREA_FILL: float = 0.22
const FAINT_AREA_WIDTH: float = 1.5
const FAINT_AREA_LINE: float = 0.7
const REMOVE_FILL: float = 0.12
## The badge on something a click removes, and where it stands from the point it marks.
const GUIDE_BADGE: float = 22.0
const GUIDE_BADGE_OFFSET: Vector2 = Vector2(21.0, -19.0)
const GUIDE_BADGE_ICON: float = 13.0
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
var _are_marks_wrong: bool = false
var _note: String = ""
var _note_place: NotePlace = NotePlace.BESIDE
var _selection: PackedVector2Array = PackedVector2Array()
var _selection_lines: PackedVector2Array = PackedVector2Array()
var _selection_note: String = ""
var _is_selection_removing: bool = false
var _guides: PackedVector2Array = PackedVector2Array()
var _strong_guides: PackedVector2Array = PackedVector2Array()
var _guide_outlines: Array[PackedVector2Array] = []
var _guide_removals: PackedVector2Array = PackedVector2Array()
var _guide_areas: Array[PackedVector2Array] = []
var _faint_guide_areas: Array[PackedVector2Array] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Marks cells, each given as its corners on the screen, with dashed outlines in the ink,
## or in red when [param are_wrong], and writes [param note] about them at [param place].
func show_marks(
	outlines: Array[PackedVector2Array],
	are_wrong: bool = false,
	note: String = "",
	place: NotePlace = NotePlace.BESIDE
) -> void:
	_marks = outlines
	_are_marks_wrong = are_wrong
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


## Shows a tool's guides: [param edges] it could act on, faint, and [param strong_edges] it
## acts on, both as pairs of points, and closed [param outlines]. With [param removals],
## the outlines are of something a click removes: they are drawn in red, with a badge at
## each of those points. Nothing given shows none.
func show_guides(
	edges: PackedVector2Array = PackedVector2Array(),
	strong_edges: PackedVector2Array = PackedVector2Array(),
	outlines: Array[PackedVector2Array] = [],
	removals: PackedVector2Array = PackedVector2Array()
) -> void:
	_guides = edges
	_strong_guides = strong_edges
	_guide_outlines = outlines
	_guide_removals = removals
	queue_redraw()


## Shows what a tool has picked: [param areas] filled, and [param faint_areas], picked
## before, filled fainter. Nothing given shows none.
func show_guide_areas(
	areas: Array[PackedVector2Array] = [], faint_areas: Array[PackedVector2Array] = []
) -> void:
	_guide_areas = areas
	_faint_guide_areas = faint_areas
	queue_redraw()


func get_guides() -> PackedVector2Array:
	return _guides


func get_strong_guides() -> PackedVector2Array:
	return _strong_guides


func get_guide_outlines() -> Array[PackedVector2Array]:
	return _guide_outlines


func get_guide_removals() -> PackedVector2Array:
	return _guide_removals


func get_guide_areas() -> Array[PackedVector2Array]:
	return _guide_areas


func get_faint_guide_areas() -> Array[PackedVector2Array]:
	return _faint_guide_areas


func get_marks() -> Array[PackedVector2Array]:
	return _marks


func are_marks_wrong() -> bool:
	return _are_marks_wrong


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
	_draw_guides(ink)
	if cursor.size() == 2:
		draw_line(cursor[0], cursor[1], ink, EDGE_WIDTH, true)
	elif cursor.size() > 2:
		var closed: PackedVector2Array = cursor.duplicate()
		closed.append(cursor[0])
		draw_polyline(closed, ink, CURSOR_WIDTH, true)


func _draw_marks(ink: Color) -> void:
	var color: Color = LevelEditorLook.REMOVE if _are_marks_wrong else ink
	for outline: PackedVector2Array in _marks:
		if _note_place != NotePlace.CHIP:
			draw_colored_polygon(outline, Color(color, MARK_FILL))
		_draw_dashed(outline, color)
	if _marks.is_empty() or _note.is_empty():
		return
	match _note_place:
		NotePlace.BESIDE:
			_write(_marks[0][0] + NOTE_OFFSET, _note, color, NOTE_FONT_SIZE)
		NotePlace.CHIP:
			var top: Vector2 = _marks[0][0]
			for corner: Vector2 in _marks[0]:
				if corner.y < top.y:
					top = corner
			var middle: Vector2 = top - Vector2(0.0, CHIP_RISE + CHIP_HEIGHT * 0.5)
			_draw_tag(middle, CHIP_HEIGHT, CHIP_PADDING, LevelEditorLook.surface_of(self), ink)
		NotePlace.BAR:
			var middle := Vector2(size.x * 0.5, size.y - BAR_FROM_BOTTOM + BAR_HEIGHT * 0.5)
			_draw_tag(middle, BAR_HEIGHT, BAR_PADDING, color, Color.WHITE, false)


func _draw_guides(ink: Color) -> void:
	for area: PackedVector2Array in _faint_guide_areas:
		_fill(area, Color(ink, FAINT_AREA_FILL))
		draw_polyline(_closed(area), Color(ink, FAINT_AREA_LINE), FAINT_AREA_WIDTH, true)
	for area: PackedVector2Array in _guide_areas:
		_fill(area, Color(ink, AREA_FILL))
		draw_polyline(_closed(area), ink, MARK_WIDTH, true)
	for index: int in range(0, _guides.size() - 1, 2):
		draw_line(_guides[index], _guides[index + 1], Color(ink, GUIDE_OPACITY), GUIDE_WIDTH, true)
	for index: int in range(0, _strong_guides.size() - 1, 2):
		draw_line(_strong_guides[index], _strong_guides[index + 1], ink, STRONG_GUIDE_WIDTH, true)
	for outline: PackedVector2Array in _guide_outlines:
		if outline.size() < 2:
			continue
		if _guide_removals.is_empty():
			draw_polyline(_closed(outline), ink, MARK_WIDTH, true)
		else:
			_fill(outline, Color(LevelEditorLook.REMOVE, REMOVE_FILL))
			_draw_dashed(outline, LevelEditorLook.REMOVE)
	for point: Vector2 in _guide_removals:
		var badge: Vector2 = point + GUIDE_BADGE_OFFSET
		draw_circle(badge, GUIDE_BADGE * 0.5, LevelEditorLook.REMOVE, true, -1.0, true)
		draw_texture_rect(
			LevelEditorIcons.texture(LevelEditorIcons.DELETE),
			Rect2(badge - Vector2.ONE * GUIDE_BADGE_ICON * 0.5, Vector2.ONE * GUIDE_BADGE_ICON),
			false
		)


## Fills [param area] with [param color]. An area that crosses itself, as the outline of a
## ramp bent tight can, is left empty: it has no inside to fill.
func _fill(area: PackedVector2Array, color: Color) -> void:
	if area.size() >= 3 and not Geometry2D.triangulate_polygon(area).is_empty():
		draw_colored_polygon(area, color)


func _closed(outline: PackedVector2Array) -> PackedVector2Array:
	var closed: PackedVector2Array = outline.duplicate()
	if not outline.is_empty():
		closed.append(outline[0])
	return closed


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
