class_name LevelEditorLevelsWindow
extends Control
## The levels window: a sheet of dark glass over the editor with every level as a card. A
## card shows the level's picture, whether it is ready to be played, its name and when it
## was saved, with Open, Duplicate and Delete. There is a search, and a card for a new
## level. A level that ships with the game, and the one being edited, have no Delete. A row
## at the bottom asks before a level is deleted, and asks what to do with changes not yet
## saved before the level being edited is left. It only asks: the editor's loop opens,
## copies and deletes.

signal open_requested(path: String)
signal duplicate_requested(path: String)
signal delete_requested(path: String)
signal new_requested
## The person answered the question about changes not yet saved: SAVE, DISCARD or CANCEL.
signal unsaved_answered(answer: StringName)
signal closed

const SAVE: StringName = &"save"
const DISCARD: StringName = &"discard"
const CANCEL: StringName = &"cancel"
const GLASS_SHADER: Shader = preload("res://scenes/core/level_editor/level_editor_glass.gdshader")
const MONTHS: PackedStringArray = [
	"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
]
const READY_HINT: String = "Ready to play: no issues found"

## The window, and the room between its outline and what is in it.
const WINDOW_SIZE: Vector2 = Vector2(880.0, 610.0)
const WINDOW_RADIUS: float = 20.0
const SIDE_PADDING: float = 24.0
const TOP_PADDING: float = 20.0
const BOTTOM_PADDING: float = 28.0
const GAP: int = 14
const HEAD_HEIGHT: float = 36.0
const CLOSE_ICON: float = 14.0
## The row with the search and the count.
const BAR_HEIGHT: float = 32.0
const SEARCH_WIDTH: float = 240.0
const SEARCH_ICON: float = 14.0
const SEARCH_FIELD_HEIGHT: float = 26.0
const SEARCH_LINE: float = 0.45
const COUNT_SIZE: int = 12
const COUNT_STRENGTH: float = 0.7
const COUNT_PADDING: float = 12.0
## The cards: the room above them, between them, and between them and the scroll bar.
const CARDS_TOP: int = 12
const CARDS_RIGHT: int = 6
const CARDS_BOTTOM: int = 16
const CARD_GAPS: Vector2i = Vector2i(14, 24)
const SCROLL_TRACK: Color = Color(0.5, 0.5, 0.5, 0.3)
const PICTURE_SIZE: Vector2 = Vector2(262.0, 150.0)
const CARD_GAP: int = 8
## Between a card's two lines of words: 3 in the design, one less here because each line
## is a whole number of units high, so the two take the design's height.
const TEXT_GAP: int = 2
const TEXT_HEIGHT: float = 31.0
const BUTTON_GAP: int = 6
const BUTTON_ICON: float = 13.0
## How strong the smaller line of a card and the note of an empty search are.
const FAINT: float = 0.65
## A chip on a picture: "Open now", and whether the level is ready.
const CHIP_HEIGHT: float = 22.0
const CHIP_INSET: int = 8
const CHIP_SIDE: float = 9.0
const CHIP_DOT: float = 7.0
const CHIP_GAP: int = 6
const CHIP_STRENGTH: float = 0.6
## The card for a new level: fainter until the pointer is on it, with a dashed outline.
const NEW_STRENGTH: float = 0.8
const NEW_OUTLINE: float = 0.7
const NEW_DASH: float = 4.5
const NEW_DASH_GAP: float = 3.0
const NEW_BUTTON: float = 36.0
const NEW_PLUS: float = 16.0
const NONE_PADDING: int = 18
## The question at the bottom, and the pills that answer it.
const QUESTION_HEIGHT: float = 34.0
const ANSWER_HEIGHT: float = 30.0
const ANSWER_SIDE: float = 14.0

var _entries: Array[LevelStore.Entry] = []
## What stops each level being played, by its file: empty for a level that is ready.
var _problems: Dictionary[String, PackedStringArray] = {}
var _biomes: BiomeLibrary = BiomeLibrary.new()
var _open_path: String
## Whether the level being edited has changes not yet saved: its card says so.
var _is_open_unsaved: bool = false
var _tileset: CourseTileset
# The biome of each level's picture, read once for each list shown.
var _card_biomes: Dictionary[StringName, BiomeConfig] = {}
## Draws the picture of each level, a frame at a time.
var _pictures: LevelEditorLevelPictures = LevelEditorLevelPictures.new()
var _search: LineEdit
var _count: Label
var _cards: HFlowContainer
var _question: BoxContainer
var _question_text: Label
var _yes: LevelEditorButton
var _discard: LevelEditorButton
## The file the question is about deleting, or empty when it is about changes not saved.
var _delete_path: String
## The red a Delete answer is filled with, as the theme that button reads.
var _remove_theme: Theme = LevelEditorLook.theme(LevelEditorLook.REMOVE, LevelEditorLook.INK)


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The glass is dark over every biome: white ink on it, whatever the sky behind.
	theme = LevelEditorLook.theme(LevelEditorLook.INK, LevelEditorLook.GLASS_SURFACE)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pictures.name = &"Pictures"
	_pictures.picture_size = PICTURE_SIZE
	_pictures.picture_made.connect(_on_picture_made)
	add_child(_pictures)
	# The glass blurs what is behind it: the screen as it is before the window is drawn.
	var behind := BackBufferCopy.new()
	behind.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(behind)
	var dialog := Control.new()
	dialog.name = &"Dialog"
	dialog.custom_minimum_size = WINDOW_SIZE
	add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog.grow_vertical = Control.GROW_DIRECTION_BOTH
	dialog.add_child(_glass())
	var frame := PanelContainer.new()
	frame.name = &"Frame"
	# The outline is one unit and a half wide: what is in the window starts on a whole
	# unit, so its words and lines stay sharp.
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = ceilf(SIDE_PADDING + LevelEditorLook.OUTLINE)
	padding.content_margin_right = floorf(SIDE_PADDING + LevelEditorLook.OUTLINE)
	padding.content_margin_top = ceilf(TOP_PADDING + LevelEditorLook.OUTLINE)
	padding.content_margin_bottom = floorf(BOTTOM_PADDING + LevelEditorLook.OUTLINE)
	frame.add_theme_stylebox_override(&"panel", padding)
	frame.draw.connect(_draw_outline.bind(frame))
	dialog.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: BoxContainer = LevelEditorWidgets.box(true, GAP)
	frame.add_child(column)
	column.add_child(_head())
	column.add_child(_bar())
	column.add_child(_cards_area())
	column.add_child(_question_row())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LevelEditorLook.SHADE)


## A click beside the window closes it.
func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close_window()


## "Last saved: 22 Dec, 18:40" for a file written at [param unix_time], seconds since 1970,
## in a place [param offset_minutes] from UTC.
static func saved_text(unix_time: int, offset_minutes: int) -> String:
	return "Last saved: " + _stamp(unix_time, offset_minutes)


## "2 of 5 levels · 4 ready": how many of the [param total] levels the search shows, when it
## hides some, and how many are [param ready] to be played.
static func count_text(shown: int, total: int, ready: int) -> String:
	var found: String = "" if shown == total else "%d of " % shown
	return "%s%d %s · %d ready" % [found, total, "level" if total == 1 else "levels", ready]


## The closed line [param outline] cut into dashes about [param dash] long with about
## [param gap] between them: a whole number of them, so the last meets the first.
static func dashes_of(
	outline: PackedVector2Array, dash: float, gap: float
) -> Array[PackedVector2Array]:
	# How far along the line each of its points is; the last is the first again.
	var marks := PackedFloat32Array([0.0])
	for index: int in outline.size():
		var next: Vector2 = outline[(index + 1) % outline.size()]
		marks.append(marks[index] + outline[index].distance_to(next))
	var length: float = marks[marks.size() - 1]
	var count: int = maxi(roundi(length / (dash + gap)), 1)
	var dashes: Array[PackedVector2Array] = []
	var index: int = 0
	for number: int in count:
		var from: float = length * number / count
		var to: float = from + length / count * dash / (dash + gap)
		var points := PackedVector2Array()
		while marks[index + 1] < from:
			index += 1
		points.append(_point_along(outline, marks, index, from))
		while marks[index + 1] < to:
			index += 1
			points.append(outline[index])
		points.append(_point_along(outline, marks, index, to))
		dashes.append(points)
	return dashes


## Opens the window on [param entries], the levels of the store. [param open_path] is the
## file of the level being edited, which gets the "Open now" chip; [param is_open_unsaved]
## says it has changes not yet saved.
func open_window(
	entries: Array[LevelStore.Entry],
	tileset: CourseTileset,
	open_path: String,
	is_open_unsaved: bool = false
) -> void:
	_search.text = ""
	_stop_asking()
	show_levels(entries, tileset, open_path, is_open_unsaved)
	visible = true


## Shows [param entries] in place of the levels listed, with the window as it is.
func show_levels(
	entries: Array[LevelStore.Entry],
	tileset: CourseTileset,
	open_path: String,
	is_open_unsaved: bool = false
) -> void:
	_entries = entries
	_tileset = tileset
	_open_path = open_path
	_is_open_unsaved = is_open_unsaved
	_problems.clear()
	_card_biomes.clear()
	# The levels may have changed since their pictures were drawn.
	_pictures.tileset = tileset
	_pictures.forget()
	for entry: LevelStore.Entry in entries:
		var messages := PackedStringArray()
		for issue: LevelIssue in LevelChecks.run(entry.level, tileset):
			messages.append(issue.message)
		_problems[entry.path] = messages
	# A question about deleting a level is about the list as it was.
	if not _delete_path.is_empty():
		_stop_asking()
	_refill()


func close_window() -> void:
	if visible:
		_stop_asking()
		visible = false
		closed.emit()


## Esc: calls off the question when one is asked, and closes the window when none is.
func go_back() -> void:
	if is_asking():
		_on_cancelled()
	else:
		close_window()


## Asks whether to save the changes to the level called [param level_name] before it is
## left, after [param note] when the last answer could not be followed. The answer comes as
## `unsaved_answered`.
func ask_about_unsaved(level_name: String, note: String = "") -> void:
	_delete_path = ""
	var question: String = "Save changes to “%s” first?" % level_name
	_ask(question if note.is_empty() else note + " " + question, "Save")


## Whether a question waits for its answer.
func is_asking() -> bool:
	return _question.visible


static func _stamp(unix_time: int, offset_minutes: int) -> String:
	var when: Dictionary = Time.get_datetime_dict_from_unix_time(unix_time + offset_minutes * 60)
	var month: int = when["month"]
	return "%d %s, %02d:%02d" % [when["day"], MONTHS[month - 1], when["hour"], when["minute"]]


static func _point_along(
	outline: PackedVector2Array, marks: PackedFloat32Array, index: int, distance: float
) -> Vector2:
	var span: float = marks[index + 1] - marks[index]
	var share: float = (distance - marks[index]) / span if span > 0.0 else 0.0
	return outline[index].lerp(outline[(index + 1) % outline.size()], clampf(share, 0.0, 1.0))


## Smaller, fainter words: [param strength] of the ink.
static func _faint(
	text: String, strength: float, font_size: int = LevelEditorLook.NOTE_SIZE
) -> Label:
	var label: Label = LevelEditorWidgets.note(text)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Color(LevelEditorLook.INK, strength))
	return label


## Words that end in "…" where there is no room for all of them.
static func _clipped(label: Label) -> Label:
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## The glass behind the window: the editor shows through it blurred and darker.
func _glass() -> Control:
	var glass := Panel.new()
	glass.name = &"Glass"
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color.WHITE
	sheet.set_corner_radius_all(roundi(WINDOW_RADIUS))
	glass.add_theme_stylebox_override(&"panel", sheet)
	var blur := ShaderMaterial.new()
	blur.shader = GLASS_SHADER
	blur.set_shader_parameter(&"tint", LevelEditorLook.GLASS)
	glass.material = blur
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return glass


func _draw_outline(frame: Control) -> void:
	var inset: float = LevelEditorLook.OUTLINE * 0.5
	var points: PackedVector2Array = LevelEditorButton.rounded_outline(
		Rect2(Vector2.ZERO, frame.size).grow(-inset), WINDOW_RADIUS - inset
	)
	points.append(points[0])
	frame.draw_polyline(points, LevelEditorLook.ink_of(frame), LevelEditorLook.OUTLINE, true)


func _head() -> Control:
	var head: BoxContainer = LevelEditorWidgets.box(false)
	head.custom_minimum_size.y = HEAD_HEIGHT
	var title: Label = LevelEditorWidgets.label("Levels", LevelEditorLook.WINDOW_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close: LevelEditorButton = LevelEditorWidgets.round_button(
		LevelEditorIcons.CLOSE, "Close (Esc)", LevelEditorWidgets.BAR_SIZE
	)
	close.name = &"Close"
	close.icon_size = CLOSE_ICON
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_window)
	head.add_child(close)
	return head


func _bar() -> Control:
	var bar: BoxContainer = LevelEditorWidgets.box(false, 0)
	bar.custom_minimum_size.y = BAR_HEIGHT
	var search: BoxContainer = LevelEditorWidgets.box(false)
	search.custom_minimum_size = Vector2(SEARCH_WIDTH, BAR_HEIGHT)
	search.draw.connect(_draw_search_line.bind(search))
	search.add_child(LevelEditorWidgets.picture(LevelEditorIcons.SEARCH, SEARCH_ICON))
	_search = LevelEditorWidgets.field("Search levels", false)
	_search.name = &"Search"
	_search.custom_minimum_size.y = SEARCH_FIELD_HEIGHT
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state: StringName in [&"normal", &"focus"]:
		_search.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_search.text_changed.connect(func(_text: String) -> void: _refill())
	search.add_child(_search)
	bar.add_child(search)
	_count = _faint("", COUNT_STRENGTH, COUNT_SIZE)
	_count.name = &"Count"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_count)
	var room := Control.new()
	room.custom_minimum_size.x = COUNT_PADDING
	bar.add_child(room)
	return bar


func _draw_search_line(search: Control) -> void:
	var y: float = search.size.y - LevelEditorLook.OUTLINE * 0.5
	var color := Color(LevelEditorLook.ink_of(search), SEARCH_LINE)
	search.draw_line(Vector2(0.0, y), Vector2(search.size.x, y), color, LevelEditorLook.OUTLINE)


## The cards, in rows that wrap, with a scroll bar that always shows.
func _cards_area() -> Control:
	var area := MarginContainer.new()
	area.add_theme_constant_override(&"margin_top", CARDS_TOP)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_style_scroll_bar(scroll.get_v_scroll_bar())
	area.add_child(scroll)
	var sheet := MarginContainer.new()
	sheet.add_theme_constant_override(&"margin_right", CARDS_RIGHT)
	sheet.add_theme_constant_override(&"margin_bottom", CARDS_BOTTOM)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sheet)
	_cards = HFlowContainer.new()
	_cards.name = &"Cards"
	_cards.add_theme_constant_override(&"h_separation", CARD_GAPS.x)
	_cards.add_theme_constant_override(&"v_separation", CARD_GAPS.y)
	sheet.add_child(_cards)
	return area


## The scroll bar of the cards: a grey track that always shows, with a bar in the full ink
## when there is something to scroll.
func _style_scroll_bar(bar: ScrollBar) -> void:
	var radius: int = roundi(LevelEditorLook.SCROLLBAR_WIDTH * 0.5)
	var track := StyleBoxFlat.new()
	track.bg_color = SCROLL_TRACK
	track.content_margin_left = LevelEditorLook.SCROLLBAR_WIDTH * 0.5
	track.content_margin_right = LevelEditorLook.SCROLLBAR_WIDTH * 0.5
	track.set_corner_radius_all(radius)
	for part: StringName in [&"scroll", &"scroll_focus"]:
		bar.add_theme_stylebox_override(part, track)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = LevelEditorLook.INK
	grabber.set_corner_radius_all(radius)
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(part, grabber)
	bar.changed.connect(
		func() -> void: grabber.bg_color.a = 1.0 if bar.max_value > bar.page else 0.0
	)


func _question_row() -> Control:
	_question = LevelEditorWidgets.box(false)
	_question.name = &"Question"
	_question.visible = false
	_question.custom_minimum_size.y = QUESTION_HEIGHT
	_question_text = _clipped(LevelEditorWidgets.label(""))
	_question_text.name = &"Text"
	_question.add_child(_question_text)
	_yes = _answer(&"Yes", "Save", _on_yes)
	_yes.look = LevelEditorButton.Look.INK
	_discard = _answer(&"Discard", "Discard", _on_discarded)
	_answer(&"Cancel", "Cancel", _on_cancelled)
	return _question


func _answer(button_name: StringName, text: String, pressed: Callable) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.pill(text)
	button.name = button_name
	button.height = ANSWER_HEIGHT
	button.side = ANSWER_SIDE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(pressed)
	_question.add_child(button)
	return button


func _refill() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var wanted: String = _search.text.strip_edges().to_lower()
	var ready: int = 0
	var shown: int = 0
	for entry: LevelStore.Entry in _entries:
		if _problems[entry.path].is_empty():
			ready += 1
		if wanted.is_empty() or entry.level.name.to_lower().contains(wanted):
			shown += 1
			_cards.add_child(_card(entry, _problems[entry.path]))
	if wanted.is_empty():
		_cards.add_child(_new_card())
	elif shown == 0:
		_cards.add_child(_none_note())
	_count.text = count_text(shown, _entries.size(), ready)


func _card(entry: LevelStore.Entry, problems: PackedStringArray) -> Control:
	var is_open: bool = entry.path == _open_path
	var card: BoxContainer = LevelEditorWidgets.box(true, CARD_GAP)
	card.name = entry.path.get_file().get_basename()
	var picture := LevelEditorLevelPreview.new()
	picture.name = &"Picture"
	picture.custom_minimum_size = PICTURE_SIZE
	var biome: BiomeConfig = _card_biome(entry.level.biome)
	picture.show_sky(biome)
	picture.picture = _pictures.texture_of(entry.path, entry.level, biome)
	card.add_child(picture)
	if is_open:
		var open_now: Control = _chip(&"OpenNow", "Open now")
		picture.add_child(open_now)
		open_now.position = Vector2.ONE * CHIP_INSET
	var is_ready: bool = problems.is_empty()
	var status: Control = _chip(
		&"Status",
		"Ready" if is_ready else "Needs work",
		LevelEditorLook.OK if is_ready else LevelEditorLook.REMOVE
	)
	status.tooltip_text = READY_HINT if is_ready else " · ".join(problems)
	picture.add_child(status)
	# From the picture's top right corner, as wide as its words need.
	status.anchor_left = 1.0
	status.anchor_right = 1.0
	status.offset_left = -CHIP_INSET
	status.offset_right = -CHIP_INSET
	status.offset_top = CHIP_INSET
	status.offset_bottom = CHIP_INSET
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.add_child(_card_foot(entry, is_open))
	return card


## Under a card's picture: the level's name over when it was saved, and its buttons.
func _card_foot(entry: LevelStore.Entry, is_open: bool) -> Control:
	var foot: BoxContainer = LevelEditorWidgets.box(false)
	var words: BoxContainer = LevelEditorWidgets.box(true, TEXT_GAP)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.custom_minimum_size.y = TEXT_HEIGHT
	var level_name: Label = _clipped(
		LevelEditorWidgets.label(entry.level.name, LevelEditorLook.HEADING)
	)
	level_name.name = &"Name"
	words.add_child(level_name)
	var saved: Label = _clipped(_faint(_saved_line(entry, is_open), FAINT))
	saved.name = &"Saved"
	words.add_child(saved)
	foot.add_child(words)
	var buttons: BoxContainer = LevelEditorWidgets.box(false, BUTTON_GAP)
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not is_open:
		_card_button(
			buttons, LevelEditorIcons.OPEN, "Open this level", open_requested.emit.bind(entry.path)
		)
	_card_button(
		buttons, LevelEditorIcons.DUPLICATE, "Duplicate", duplicate_requested.emit.bind(entry.path)
	)
	if not entry.is_shipped and not is_open:
		_card_button(buttons, LevelEditorIcons.DELETE, "Delete", _on_delete.bind(entry.path))
	foot.add_child(buttons)
	return foot


## When the level of [param entry] was saved, as its card says it.
func _saved_line(entry: LevelStore.Entry, is_open: bool) -> String:
	var has_changes: bool = is_open and _is_open_unsaved
	if entry.is_shipped:
		return "Unsaved changes · comes with the game" if has_changes else "Comes with the game"
	var offset: int = Time.get_time_zone_from_system()["bias"]
	if has_changes:
		return "Unsaved changes · last saved: " + _stamp(entry.saved_at, offset)
	return saved_text(entry.saved_at, offset)


## A round button of a card, named after its icon: "Open", "Duplicate", "Delete".
func _card_button(parent: Control, icon: StringName, hint: String, pressed: Callable) -> void:
	var button: LevelEditorButton = LevelEditorWidgets.round_button(
		icon, hint, LevelEditorWidgets.CARD_SIZE
	)
	button.name = String(icon).capitalize()
	button.icon_size = BUTTON_ICON
	button.pressed.connect(pressed)
	parent.add_child(button)


## A chip on a picture: words on dark glass, after a dot in [param dot] when it has one.
func _chip(chip_name: StringName, text: String, dot: Color = Color.TRANSPARENT) -> Control:
	var chip := PanelContainer.new()
	chip.name = chip_name
	chip.custom_minimum_size.y = CHIP_HEIGHT
	var back := StyleBoxFlat.new()
	back.bg_color = Color(LevelEditorLook.GLASS, CHIP_STRENGTH)
	back.set_corner_radius_all(roundi(CHIP_HEIGHT * 0.5))
	back.content_margin_left = CHIP_SIDE
	back.content_margin_right = CHIP_SIDE
	chip.add_theme_stylebox_override(&"panel", back)
	var row: BoxContainer = LevelEditorWidgets.box(false, CHIP_GAP)
	chip.add_child(row)
	if dot.a > 0.0:
		back.content_margin_left = CHIP_SIDE - 1.0
		var mark := Control.new()
		mark.custom_minimum_size = Vector2.ONE * CHIP_DOT
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(
			func() -> void:
				var middle: Vector2 = mark.size * 0.5
				mark.draw_circle(middle, CHIP_DOT * 0.5, dot, true, -1.0, true)
		)
		row.add_child(mark)
	var words: Label = LevelEditorWidgets.label(text)
	words.name = &"Words"
	words.add_theme_font_size_override(&"font_size", LevelEditorLook.NOTE_SIZE)
	row.add_child(words)
	return chip


## The card that starts a new level: all of it is one button.
func _new_card() -> Control:
	var card := BaseButton.new()
	card.name = &"New"
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.custom_minimum_size = PICTURE_SIZE + Vector2(0.0, CARD_GAP + TEXT_HEIGHT)
	card.modulate.a = NEW_STRENGTH
	card.mouse_entered.connect(func() -> void: card.modulate.a = 1.0)
	card.mouse_exited.connect(func() -> void: card.modulate.a = NEW_STRENGTH)
	card.draw.connect(_draw_new_card.bind(card))
	card.pressed.connect(new_requested.emit)
	var words: BoxContainer = LevelEditorWidgets.box(true, TEXT_GAP)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(LevelEditorWidgets.label("New level", LevelEditorLook.HEADING))
	words.add_child(_faint("Empty grid, one layer", FAINT))
	card.add_child(words)
	words.anchor_right = 1.0
	words.offset_top = PICTURE_SIZE.y + CARD_GAP
	words.offset_bottom = PICTURE_SIZE.y + CARD_GAP + TEXT_HEIGHT
	return card


## The dashed box of the new level's card, with a round plus in its middle.
func _draw_new_card(card: Control) -> void:
	var ink: Color = LevelEditorLook.ink_of(card)
	var inset: float = LevelEditorLook.OUTLINE * 0.5
	var outline: PackedVector2Array = LevelEditorButton.rounded_outline(
		Rect2(Vector2.ZERO, PICTURE_SIZE).grow(-inset),
		LevelEditorLevelPreview.CORNER_RADIUS - inset
	)
	for dash: PackedVector2Array in dashes_of(outline, NEW_DASH, NEW_DASH_GAP):
		card.draw_polyline(dash, Color(ink, NEW_OUTLINE), LevelEditorLook.OUTLINE, true)
	var middle: Vector2 = PICTURE_SIZE * 0.5
	card.draw_arc(
		middle, NEW_BUTTON * 0.5 - inset, 0.0, TAU, 48, ink, LevelEditorLook.OUTLINE, true
	)
	var plus: Texture2D = LevelEditorIcons.texture(LevelEditorIcons.PLUS)
	var corner: Vector2 = middle - Vector2.ONE * NEW_PLUS * 0.5
	card.draw_texture_rect(plus, Rect2(corner, Vector2.ONE * NEW_PLUS), false, ink)


## What shows in place of the cards when the search finds none.
func _none_note() -> Control:
	var holder := MarginContainer.new()
	holder.name = &"None"
	holder.add_theme_constant_override(&"margin_top", NONE_PADDING)
	holder.add_theme_constant_override(&"margin_bottom", NONE_PADDING)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var note: Label = _faint("No level matches the search.", FAINT, LevelEditorLook.CONTROL_SIZE)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(note)
	return holder


func _ask(question: String, yes: String) -> void:
	var is_delete: bool = not _delete_path.is_empty()
	_question_text.text = question
	_yes.text = yes
	_yes.theme = _remove_theme if is_delete else null
	_discard.visible = not is_delete
	_question.visible = true


func _stop_asking() -> void:
	_delete_path = ""
	_question.visible = false


## Delete asks first, in the row at the bottom.
func _on_delete(path: String) -> void:
	_delete_path = path
	var level_name: String = ""
	for entry: LevelStore.Entry in _entries:
		if entry.path == path:
			level_name = entry.level.name
	_ask("Delete “%s”? This cannot be undone." % level_name, "Delete")


func _on_yes() -> void:
	var path: String = _delete_path
	_stop_asking()
	if path.is_empty():
		unsaved_answered.emit(SAVE)
	else:
		delete_requested.emit(path)


func _on_discarded() -> void:
	_stop_asking()
	unsaved_answered.emit(DISCARD)


func _on_cancelled() -> void:
	var is_about_unsaved: bool = _delete_path.is_empty()
	_stop_asking()
	if is_about_unsaved:
		unsaved_answered.emit(CANCEL)


## Puts the picture just made on the card of its level, if the card is still listed.
func _on_picture_made(path: String) -> void:
	var card: Node = _cards.get_node_or_null(path.get_file().get_basename())
	if card != null:
		var shown: LevelEditorLevelPreview = card.get_node(^"Picture")
		shown.picture = _pictures.texture_of(path, null, null)


func _card_biome(id: StringName) -> BiomeConfig:
	if not _card_biomes.has(id):
		var biome: BiomeFile = _biomes.read(id)
		if biome.biome == null:
			biome = _biomes.read(BiomeLibrary.DEFAULT)
		_card_biomes[id] = biome.biome
	return _card_biomes[id]
