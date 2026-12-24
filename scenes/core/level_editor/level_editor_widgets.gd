@abstract class_name LevelEditorWidgets
## The few kinds of control the level editor is made of, each built the way its design sheet
## sizes it: pills, round icon buttons, plain text, a line to type on and a slider. One
## place for their sizes; their colours and type come from the theme (see LevelEditorLook).

const HEIGHT: float = 28.0
const SMALL_HEIGHT: float = 26.0
## A small pill that only names a key is lower still.
const KEY_HEIGHT: float = 24.0
## The circle a step's number is written in.
const STEP_SIZE: float = 20.0
## The diameters of round buttons: a tool, a button of the top and bottom bars, one on the
## grid or a card, and the small one that adds a layer.
const TOOL_SIZE: float = 36.0
const BAR_SIZE: float = 32.0
const CARD_SIZE: float = 28.0
const MINI_SIZE: float = 22.0
const GAP: int = 8
const SLIDER_WIDTH: float = 112.0
const SHORT_SLIDER_WIDTH: float = 72.0
const FIELD_HEIGHT: float = 28.0


## A pill with [param text] on it, after the icon called [param icon] when one is named.
## [param hint] shows when the pointer rests on it.
static func pill(
	text: String, hint: String = "", icon: StringName = &"", is_small: bool = false
) -> LevelEditorButton:
	var button := LevelEditorButton.new()
	button.text = text
	button.tooltip_text = hint
	button.icon = LevelEditorIcons.texture(icon)
	button.height = SMALL_HEIGHT if is_small else HEIGHT
	return button


## A pill that stays down when it is on.
static func toggle(
	text: String, hint: String = "", icon: StringName = &"", is_small: bool = false
) -> LevelEditorButton:
	var button: LevelEditorButton = pill(text, hint, icon, is_small)
	button.toggle_mode = true
	return button


## A pill that is one of the choices of [param group]: picking it lets the others go. It is
## named after its [param text], and down when [param is_on].
static func choice(
	group: ButtonGroup, text: String, hint: String, icon: StringName, is_on: bool
) -> LevelEditorButton:
	var button: LevelEditorButton = toggle(text, hint, icon)
	button.name = text
	button.button_group = group
	button.set_pressed_no_signal(is_on)
	return button


## A pill that only tells what a key does: it cannot be clicked.
static func key_pill(text: String, key: String, is_small: bool = false) -> LevelEditorButton:
	var button: LevelEditorButton = pill(text)
	button.key_hint = key
	if is_small:
		button.height = KEY_HEIGHT
		button.font_size = LevelEditorLook.NOTE_SIZE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	return button


## A round button [param diameter] across with the icon called [param icon].
static func round_button(
	icon: StringName,
	hint: String = "",
	diameter: float = BAR_SIZE,
	look: LevelEditorButton.Look = LevelEditorButton.Look.OUTLINE
) -> LevelEditorButton:
	var button := LevelEditorButton.new()
	button.icon = LevelEditorIcons.texture(icon)
	button.tooltip_text = hint
	button.height = diameter
	button.icon_size = roundf(diameter * 0.5)
	button.look = look
	return button


## An icon alone, with no outline, on a button of [param size].
static func bare(
	icon: StringName, hint: String, size: Vector2, icon_size: float
) -> LevelEditorButton:
	# A round button is as wide as it is high: the narrower side is its own size, so the
	# size asked for is the one it gets.
	var button: LevelEditorButton = round_button(
		icon, hint, minf(size.x, size.y), LevelEditorButton.Look.BARE
	)
	button.custom_minimum_size = size
	button.icon_size = icon_size
	return button


## Plain text. [param kind] is one of the kinds of label LevelEditorLook names, or empty for
## the text of a control.
static func label(text: String, kind: StringName = &"") -> Label:
	var made := Label.new()
	made.text = text
	made.theme_type_variation = kind
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


## A note: smaller and fainter text that says how things stand.
static func note(text: String) -> Label:
	return label(text, LevelEditorLook.NOTE_LABEL)


## A line to type on: an underline and nothing else, or not even that when
## [param is_underlined] is false. Esc leaves the line, and goes no further: it does not
## close what the line is in. With [param is_escape_undoing] Esc also puts back what the line
## said when it was entered.
static func field(
	placeholder: String, is_underlined: bool = true, is_escape_undoing: bool = false
) -> LineEdit:
	var made := LineEdit.new()
	made.placeholder_text = placeholder
	made.custom_minimum_size.y = FIELD_HEIGHT
	made.caret_blink = true
	var before: Array[String] = [""]
	made.focus_entered.connect(func() -> void: before[0] = made.text)
	made.gui_input.connect(
		func(event: InputEvent) -> void:
			var key: InputEventKey = event as InputEventKey
			if key != null and key.pressed and key.keycode == KEY_ESCAPE:
				if is_escape_undoing:
					made.text = before[0]
				made.release_focus()
				made.accept_event()
	)
	if is_underlined:
		made.draw.connect(underline.bind(made))
	return made


## Draws the line under [param control], in its ink or in [param color].
static func underline(control: Control, color: Color = LevelEditorLook.ink_of(control)) -> void:
	var y: float = control.size.y - LevelEditorLook.OUTLINE * 0.5
	control.draw_line(Vector2(0.0, y), Vector2(control.size.x, y), color, LevelEditorLook.OUTLINE)


## A slider [param width] wide: a thin track with a round knob. Only a press or a drag
## moves it: the wheel is the view's zoom wherever the pointer is.
static func slider(width: float = SLIDER_WIDTH) -> HSlider:
	var made := HSlider.new()
	made.focus_mode = Control.FOCUS_NONE
	made.scrollable = false
	made.custom_minimum_size = Vector2(width, HEIGHT)
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return made


## A step of a tool's gesture: its [param number] in a filled circle, then what to do.
static func step(number: int, text: String) -> BoxContainer:
	var row: BoxContainer = box(false, 10)
	row.custom_minimum_size.y = HEIGHT
	var badge := Control.new()
	badge.name = &"Number"
	badge.custom_minimum_size = Vector2.ONE * STEP_SIZE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(draw_step.bind(badge, number))
	row.add_child(badge)
	var words: Label = label(text)
	words.name = &"Words"
	row.add_child(words)
	return row


## Draws [param number] in a circle filled with the ink, over [param control].
static func draw_step(control: Control, number: int) -> void:
	var middle: Vector2 = control.size * 0.5
	control.draw_circle(middle, middle.x, LevelEditorLook.ink_of(control), true, -1.0, true)
	var font: Font = LevelEditorLook.font()
	var font_size: int = LevelEditorLook.NOTE_SIZE
	var text: String = str(number)
	var width: float = font.get_string_size(text, 0, -1.0, font_size).x
	var baseline: float = (
		middle.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	)
	control.draw_string(
		font,
		Vector2(middle.x - width * 0.5, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		LevelEditorLook.surface_of(control)
	)


## An outlined pill that holds other controls: a slider with its name, say.
static func frame(height: float = HEIGHT) -> PanelContainer:
	var made := PanelContainer.new()
	var inside := StyleBoxEmpty.new()
	inside.content_margin_left = 10.0
	inside.content_margin_right = 10.0
	made.add_theme_stylebox_override(&"panel", inside)
	made.custom_minimum_size.y = height
	made.draw.connect(outline.bind(made))
	return made


## Draws the outline of a pill round [param control], in its ink.
static func outline(control: Control) -> void:
	var inset: float = LevelEditorLook.OUTLINE * 0.5
	var box: Rect2 = Rect2(Vector2.ZERO, control.size).grow(-inset)
	var points: PackedVector2Array = LevelEditorButton.rounded_outline(box, box.size.y * 0.5)
	points.append(points[0])
	control.draw_polyline(points, LevelEditorLook.ink_of(control), LevelEditorLook.OUTLINE, true)


## The icon called [param icon] as a picture [param size] across, in the ink.
static func picture(icon: StringName, size: float) -> TextureRect:
	var made := TextureRect.new()
	made.texture = LevelEditorIcons.texture(icon)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(size, size)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.theme_changed.connect(func() -> void: made.modulate = LevelEditorLook.ink_of(made))
	made.modulate = LevelEditorLook.ink_of(made)
	return made


## An area that scrolls up and down, or sideways when [param is_sideways], with a scroll
## bar that always shows: a faint track, and a grabber in the ink only while there is
## something to scroll.
static func scroll_area(is_sideways: bool = false) -> ScrollContainer:
	var made := ScrollContainer.new()
	var bar: ScrollBar = made.get_h_scroll_bar() if is_sideways else made.get_v_scroll_bar()
	var shown: ScrollContainer.ScrollMode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	var off: ScrollContainer.ScrollMode = ScrollContainer.SCROLL_MODE_DISABLED
	made.horizontal_scroll_mode = shown if is_sideways else off
	made.vertical_scroll_mode = off if is_sideways else shown
	var half: float = LevelEditorLook.SCROLLBAR_WIDTH * 0.5
	var track := StyleBoxFlat.new()
	track.bg_color = LevelEditorLook.SCROLLBAR_TRACK
	track.set_corner_radius_all(roundi(half))
	# The track is as thick as the bar, and the grabber runs its whole length.
	for side: Side in [SIDE_TOP, SIDE_BOTTOM] if is_sideways else [SIDE_LEFT, SIDE_RIGHT]:
		track.set_content_margin(side, half)
	for part: StringName in [&"scroll", &"scroll_focus"]:
		bar.add_theme_stylebox_override(part, track)
	var grabber := StyleBoxFlat.new()
	grabber.set_corner_radius_all(roundi(half))
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(part, grabber)
	var tint: Callable = func() -> void:
		var strength: float = 1.0 if bar.max_value - bar.min_value > bar.page else 0.0
		# The ink is read from the area: while its own theme_changed is sent, a control
		# still gives the colours of the theme before.
		var color := Color(LevelEditorLook.ink_of(made), strength)
		# A style that changes tells its bar, which sends theme_changed again.
		if grabber.bg_color != color:
			grabber.bg_color = color
	bar.changed.connect(tint)
	bar.theme_changed.connect(tint)
	tint.call()
	return made


## Takes everything out of [param host] and frees it, to fill it again.
static func clear(host: Node) -> void:
	for child: Node in host.get_children():
		host.remove_child(child)
		child.queue_free()


## A row or a column that keeps its controls a gap apart.
static func box(is_vertical: bool, gap: int = GAP) -> BoxContainer:
	var made: BoxContainer = VBoxContainer.new() if is_vertical else HBoxContainer.new()
	made.add_theme_constant_override(&"separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made
