class_name LevelEditorHud
extends Control
## What the level editor draws over its view, laid out as its design shows on a screen 1280
## by 800: no panels, only outlined buttons and text over the sky. The biome and the layer
## stack are at the top left, the level's name at the top, undo, redo, save and play at the
## top right with the level's issues under Save, the tools in a column on the right with
## the picked tool's options beside it, and the grid, the phone frame and the zoom at the
## bottom left. It shows what it is told and asks for what the person clicks; the editor's
## loop decides what to do.

signal save_requested
signal levels_requested
## The biome at [param index] of the biomes shown was picked for the level.
signal biome_picked(index: int)
signal biome_new_requested
## The person asked to change the colours of the level's biome.
signal biome_edit_requested
signal play_requested
## The level's name was typed anew.
signal name_changed(text: String)
## The issue at [param index] of the issues shown was clicked.
signal issue_picked(index: int)
signal undo_requested
signal redo_requested
signal close_requested
signal grid_toggled(is_shown: bool)
## The tool at [param index] of the tools shown was picked.
signal tool_picked(index: int)
signal zoom_changed(zoom: float)

## How far the controls are from the sides of the screen, and the top bar from its top.
const MARGIN: float = 24.0
const TOP: float = 12.0
const BAR_GAP: int = 10
const NAME_MIN_WIDTH: float = 60.0
## How wide the line the level's name is typed on is.
const NAME_EDIT_WIDTH: float = 190.0
## How far the picked tool's options are from the tools, and below the top of its button.
const OPTIONS_GAP: float = 12.0
## How far a tool's whole picker is from the tools.
const PICKER_GAP: float = 24.0
const OPTIONS_DROP: float = 4.0
const ISSUES_DROP: float = 42.0
const UNSAVED_DOT: float = 9.0
const PLAY_NOTE: String = "Saved and baked. This is the level as the game runs it."
const PLAY_NOTE_FROM_BOTTOM: float = 62.0

## The layers of the level: the editor's loop listens to what it asks.
var layer_stack: LevelEditorLayerStack
## The biome the level is shown in, and the list to pick another from.
var biome_picker: LevelEditorBiomePicker
## Where the biome editor goes when it is open: under the biome, in place of the layers.
var biome_editor_slot: BoxContainer
## The outline of the phone over the view.
var phone_frame: LevelEditorPhoneFrame
## What is drawn flat over the view: the cursor and the marked cells.
var overlay: LevelEditorOverlay
## The column the picked tool's options go in, to the left of the tools.
var options: BoxContainer
## Where the picked tool's own controls float over the level: it covers the screen and
## lets the mouse through.
var floating: Control
## The ink the controls are drawn in, and the colour of the sky behind them.
var ink: Color = LevelEditorLook.INK
var surface: Color = LevelEditorLook.GLASS_SURFACE

var _top_left: BoxContainer
var _top_right: BoxContainer
var _bottom_left: BoxContainer
var _top: BoxContainer
var _name: LineEdit
var _shown_issues: PackedStringArray = []
var _shown_pick: int = -1
var _issues: BoxContainer
var _playing: BoxContainer
var _playing_name: Label
var _rename: LevelEditorButton
var _play_note: Label
var _back: LevelEditorButton
var _tools: BoxContainer
var _picked_tool: int = -1
var _are_options_centred: bool = false
var _undo: LevelEditorButton
var _redo: LevelEditorButton
var _save: LevelEditorButton
var _unsaved: Control
var _status: Label
var _is_saved: bool = true
var _file_name: String = ""
## Why the last save was refused, until the level changes or is saved.
var _save_failure: String = ""
var _grid: LevelEditorButton
var _phone: LevelEditorButton
var _zoom: HSlider
var _is_playing: bool = false
var _is_changing_biome: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = LevelEditorLook.theme(ink, surface)
	phone_frame = LevelEditorPhoneFrame.new()
	phone_frame.name = &"PhoneFrame"
	phone_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(phone_frame)
	overlay = LevelEditorOverlay.new()
	overlay.name = &"Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	floating = Control.new()
	floating.name = &"Floating"
	floating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floating.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(floating)
	_add_top_left()
	_add_top()
	_add_top_right()
	_add_bottom_left()
	_add_tools()
	_add_play_bar()
	resized.connect(_place_options)


## Shows what undo and redo would do, and whether the level has changes not yet saved.
## [param file_name] is the file the level is saved in, when it has one.
func show_history(history: LevelEditHistory, file_name: String = "") -> void:
	_undo.disabled = not history.can_undo()
	_redo.disabled = not history.can_redo()
	_undo.tooltip_text = _shortcut_hint("Undo", history.undo_label(), "Ctrl + Z")
	_redo.tooltip_text = _shortcut_hint("Redo", history.redo_label(), "Ctrl + Shift + Z")
	_is_saved = history.is_saved()
	_file_name = file_name
	_save_failure = ""
	_refresh_status()


## Shows one round button per tool, by its label and its hint, with the one at
## [param active] down. A tool shows the icon of its name. [param are_options_centred] puts
## the tool's options halfway down the screen, for a tool with a whole picker, in place of
## beside its button.
func show_tools(
	labels: PackedStringArray,
	hints: PackedStringArray,
	active: int,
	are_options_centred: bool = false
) -> void:
	for child: Node in _tools.get_children():
		_tools.remove_child(child)
		child.queue_free()
	var title: Label = LevelEditorWidgets.label("Tools", LevelEditorLook.HEADING)
	title.name = &"Title"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tools.add_child(title)
	for index: int in labels.size():
		var icon := StringName(labels[index].to_lower())
		var button: LevelEditorButton
		if LevelEditorIcons.has(icon):
			button = LevelEditorWidgets.round_button(
				icon, hints[index], LevelEditorWidgets.TOOL_SIZE
			)
		else:
			button = LevelEditorWidgets.pill(labels[index], hints[index])
		button.name = labels[index]
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.set_pressed_no_signal(index == active)
		button.pressed.connect(func() -> void: tool_picked.emit(index))
		_tools.add_child(button)
	_picked_tool = active
	_are_options_centred = are_options_centred
	_place_options.call_deferred()


## Empties the column of the picked tool's options, for another tool to fill.
func clear_options() -> void:
	for child: Node in options.get_children():
		options.remove_child(child)
		child.queue_free()


## Shows [param control] floating over the level in place of what floated there, or
## nothing when it is null. What floated there is freed.
func show_floating(control: Control) -> void:
	for child: Node in floating.get_children():
		floating.remove_child(child)
		child.queue_free()
	if control != null:
		floating.add_child(control)


## Shows the level's name. A name being typed is left alone.
func show_name(text: String) -> void:
	if _name.text != text and not _name.has_focus():
		_name.text = text
	_playing_name.text = "Playing · %s" % text


## Takes the name being typed, if one is, as the level's name.
func commit_name() -> void:
	if _name.has_focus():
		_name.release_focus()


## Lists what is wrong with the level under the Save button, one pill each, with the one
## at [param picked] down, or none when it is -1. An empty list shows nothing.
func show_issues(messages: PackedStringArray, picked: int = -1) -> void:
	# A drag asks again and again with the same list: its buttons are kept.
	if messages == _shown_issues and picked == _shown_pick:
		return
	_shown_issues = messages
	_shown_pick = picked
	for child: Node in _issues.get_children():
		_issues.remove_child(child)
		child.queue_free()
	if not messages.is_empty():
		_issues.add_child(_issues_heading(messages.size()))
	for index: int in messages.size():
		var line: LevelEditorButton = LevelEditorWidgets.toggle(
			messages[index], "Show the tiles this is about", &"", true
		)
		line.name = "Issue%d" % index
		line.dot = LevelEditorLook.REMOVE
		line.size_flags_horizontal = Control.SIZE_SHRINK_END
		line.set_pressed_no_signal(index == picked)
		line.pressed.connect(func() -> void: issue_picked.emit(index))
		_issues.add_child(line)
	_refresh_status()


## Lists the biomes by [param labels] with the one at [param picked] chosen, and New biome
## after them. [param can_change] says the chosen one is the person's own, which Edit biome
## changes. [param skies] gives each biome's sky colours, for its swatch.
func show_biomes(
	labels: PackedStringArray, picked: int, can_change: bool, skies: Array[PackedColorArray] = []
) -> void:
	biome_picker.show_biomes(labels, skies, picked, can_change and not _is_changing_biome)


## Says the level could not be saved, in place of the saved status, until the level changes
## or is saved.
func show_save_failed(reason: String) -> void:
	_save_failure = reason
	_refresh_status()


## Shows the zoom of the view on the slider, within the view's limits.
func show_zoom(zoom: float) -> void:
	_zoom.set_value_no_signal(zoom)


## Draws everything in the ink that reads on [param sky], the colour behind the controls,
## which is also the colour of what the ink fills.
func show_over(sky: Color) -> void:
	var wanted: Color = LevelEditorLook.ink_over(sky)
	if wanted == ink and sky == surface:
		return
	ink = wanted
	surface = sky
	theme = LevelEditorLook.theme(ink, surface)
	phone_frame.ink = ink


## Puts every control away for a play-test, which has the screen to itself but for the
## phone frame, what is playing and the way back, or shows them again. [param shade] is
## the colour round the phone while the level plays.
func show_playing(is_playing: bool, shade: Color = Color.BLACK) -> void:
	_is_playing = is_playing
	for child: Node in get_children():
		if child is Control and child != phone_frame:
			var control: Control = child
			control.visible = not is_playing
	for shown: Control in [_playing, _back, _play_note]:
		shown.visible = is_playing
	phone_frame.is_playing = is_playing
	if is_playing:
		phone_frame.shade = shade
		phone_frame.visible = true
	else:
		phone_frame.visible = _phone.button_pressed
		_refresh_left_column()


## Makes room for the biome editor: the layers and the tools are put away while a biome is
## changed, and shown again after.
func show_changing_biome(is_changing: bool) -> void:
	_is_changing_biome = is_changing
	biome_picker.set_open(false)
	_refresh_left_column()


func _refresh_left_column() -> void:
	if _is_playing:
		return
	layer_stack.visible = not _is_changing_biome
	_tools.visible = not _is_changing_biome
	options.visible = not _is_changing_biome
	biome_editor_slot.visible = _is_changing_biome


func _add_top_left() -> void:
	_top_left = _corner(&"TopLeft", Control.PRESET_TOP_LEFT, true, 12)
	_top_left.offset_top = MARGIN
	biome_picker = LevelEditorBiomePicker.new()
	biome_picker.name = &"Biome"
	biome_picker.biome_picked.connect(func(index: int) -> void: biome_picked.emit(index))
	biome_picker.new_requested.connect(biome_new_requested.emit)
	biome_picker.edit_requested.connect(biome_edit_requested.emit)
	_top_left.add_child(biome_picker)
	biome_editor_slot = LevelEditorWidgets.box(true, 0)
	biome_editor_slot.name = &"BiomeEditor"
	biome_editor_slot.visible = false
	_top_left.add_child(biome_editor_slot)
	var holder := MarginContainer.new()
	holder.name = &"Layers"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_constant_override(&"margin_top", 8)
	layer_stack = LevelEditorLayerStack.new()
	layer_stack.name = &"LayerStack"
	holder.add_child(layer_stack)
	_top_left.add_child(holder)
	layer_stack.visibility_changed.connect(func() -> void: holder.visible = layer_stack.visible)


func _add_top() -> void:
	_top = _corner(&"Top", Control.PRESET_CENTER_TOP, false, 4)
	_top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top.custom_minimum_size.y = LevelEditorWidgets.BAR_SIZE
	_name = LevelEditorWidgets.field("Name the level", false, true)
	_name.name = &"Name"
	_name.tooltip_text = "Rename the level"
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.expand_to_text_length = true
	_name.custom_minimum_size = Vector2(NAME_MIN_WIDTH, LevelEditorWidgets.FIELD_HEIGHT)
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.max_length = LevelFile.MAX_NAME_LENGTH
	_name.add_theme_font_size_override(&"font_size", LevelEditorLook.TITLE_SIZE)
	_name.add_theme_font_override(&"font", LevelEditorLook.font())
	# The name is plain text until it is typed in: only then does it have its line.
	_name.draw.connect(
		func() -> void:
			if _name.has_focus():
				LevelEditorWidgets.underline(_name)
	)
	_name.text_submitted.connect(_on_name_submitted)
	_name.focus_exited.connect(func() -> void: _on_name_submitted(_name.text))
	_name.focus_entered.connect(_show_naming.bind(true))
	_name.focus_exited.connect(_show_naming.bind(false))
	_top.add_child(_name)
	var rename: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.EDIT, "Rename the level", Vector2(16.0, 28.0), 13.0
	)
	rename.name = &"Rename"
	_rename = rename
	rename.pressed.connect(
		func() -> void:
			_name.grab_focus()
			_name.select_all()
	)
	_top.add_child(rename)
	var levels: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.CHEVRON,
		"Levels: new, open, duplicate, delete (Ctrl + O)",
		Vector2(24.0, 28.0),
		14.0
	)
	levels.name = &"Levels"
	levels.pressed.connect(levels_requested.emit)
	_top.add_child(levels)


func _add_top_right() -> void:
	_top_right = _corner(&"TopRight", Control.PRESET_TOP_RIGHT, false, BAR_GAP)
	_top_right.custom_minimum_size.y = LevelEditorWidgets.BAR_SIZE
	_status = LevelEditorWidgets.note("")
	_status.name = &"Status"
	_top_right.add_child(_status)
	var space := Control.new()
	space.custom_minimum_size.x = 4.0
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right.add_child(space)
	_undo = _bar_button(&"Undo", LevelEditorIcons.UNDO, "Undo (Ctrl + Z)", undo_requested)
	_redo = _bar_button(&"Redo", LevelEditorIcons.REDO, "Redo (Ctrl + Shift + Z)", redo_requested)
	_save = _bar_button(&"Save", LevelEditorIcons.SAVE, "Save (Ctrl + S)", save_requested)
	_unsaved = Control.new()
	_unsaved.name = &"Unsaved"
	_unsaved.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unsaved.size = Vector2.ONE * UNSAVED_DOT
	_unsaved.position = Vector2(LevelEditorWidgets.BAR_SIZE - UNSAVED_DOT + 1.0, -1.0)
	_unsaved.draw.connect(_draw_unsaved)
	_unsaved.visible = false
	_save.add_child(_unsaved)
	var play: LevelEditorButton = _bar_button(
		&"Play", LevelEditorIcons.PLAY, "Play-test (Ctrl + Enter)", play_requested
	)
	play.look = LevelEditorButton.Look.INK
	_issues = _corner(&"Issues", Control.PRESET_TOP_RIGHT, true, 4)
	_issues.offset_top = TOP + ISSUES_DROP
	# Under the Save button: its right side is one button and one gap in from the margin.
	var inset: float = MARGIN + LevelEditorWidgets.BAR_SIZE + BAR_GAP
	_issues.offset_left -= inset - MARGIN
	_issues.offset_right = -inset
	_issues.alignment = BoxContainer.ALIGNMENT_BEGIN


func _add_bottom_left() -> void:
	_bottom_left = _corner(&"BottomLeft", Control.PRESET_BOTTOM_LEFT, true, BAR_GAP)
	_bottom_left.offset_bottom = -MARGIN
	_grid = LevelEditorWidgets.round_button(LevelEditorIcons.GRID, "Show or hide the grid")
	_grid.name = &"Grid"
	_grid.toggle_mode = true
	_grid.button_pressed = true
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_grid.toggled.connect(func(is_on: bool) -> void: grid_toggled.emit(is_on))
	_bottom_left.add_child(_grid)
	var view: BoxContainer = LevelEditorWidgets.box(false, 14)
	view.name = &"View"
	_bottom_left.add_child(view)
	_phone = LevelEditorWidgets.round_button(
		LevelEditorIcons.PHONE, "Show or hide the phone preview"
	)
	_phone.name = &"Phone"
	_phone.toggle_mode = true
	_phone.button_pressed = true
	_phone.toggled.connect(func(is_on: bool) -> void: phone_frame.visible = is_on)
	view.add_child(_phone)
	var zoom: BoxContainer = LevelEditorWidgets.box(false, 8)
	zoom.name = &"ZoomRow"
	view.add_child(zoom)
	var icon_size := Vector2(20.0, 28.0)
	var out: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.ZOOM_OUT, "Zoom out", icon_size, 16.0
	)
	out.name = &"ZoomOut"
	out.pressed.connect(func() -> void: zoom_changed.emit(_zoom.value / LevelEditorView.ZOOM_STEP))
	zoom.add_child(out)
	_zoom = LevelEditorWidgets.slider()
	_zoom.name = &"Zoom"
	_zoom.tooltip_text = "Zoom"
	_zoom.min_value = LevelEditorView.ZOOM_MIN
	_zoom.max_value = LevelEditorView.ZOOM_MAX
	_zoom.step = 0.01
	_zoom.value = 1.0
	_zoom.value_changed.connect(func(value: float) -> void: zoom_changed.emit(value))
	zoom.add_child(_zoom)
	var closer: LevelEditorButton = LevelEditorWidgets.bare(
		LevelEditorIcons.ZOOM_IN, "Zoom in", icon_size, 16.0
	)
	closer.name = &"ZoomIn"
	closer.pressed.connect(
		func() -> void: zoom_changed.emit(_zoom.value * LevelEditorView.ZOOM_STEP)
	)
	zoom.add_child(closer)


func _add_tools() -> void:
	_tools = _corner(&"Tools", Control.PRESET_CENTER_RIGHT, true, BAR_GAP)
	_tools.grow_vertical = Control.GROW_DIRECTION_BOTH
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_tools.sort_children.connect(_place_options, CONNECT_DEFERRED)
	options = LevelEditorWidgets.box(true, 6)
	options.name = &"Options"
	options.minimum_size_changed.connect(_place_options, CONNECT_DEFERRED)
	options.child_order_changed.connect(_place_options, CONNECT_DEFERRED)
	options.child_entered_tree.connect(_on_option_added)
	add_child(options)


## The play-test's own few controls: what is playing, the way back and a note. They are
## white whatever the biome, over the dark the phone is framed in.
func _add_play_bar() -> void:
	var white: Theme = LevelEditorLook.theme(LevelEditorLook.INK, LevelEditorLook.GLASS_SURFACE)
	_playing = _corner(&"Playing", Control.PRESET_CENTER_TOP, false, 8)
	_playing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_playing.offset_top = TOP + 2.0
	_playing.custom_minimum_size.y = LevelEditorWidgets.HEIGHT
	_playing.theme = white
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(8.0, 8.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(
		func() -> void: dot.draw_circle(dot.size * 0.5, 4.0, LevelEditorLook.OK, true, -1.0, true)
	)
	_playing.add_child(dot)
	_playing_name = LevelEditorWidgets.label("Playing", LevelEditorLook.HEADING)
	_playing_name.name = &"Name"
	_playing.add_child(_playing_name)
	_back = LevelEditorWidgets.pill(
		"Back to editing", "Stop playing the level", LevelEditorIcons.STOP
	)
	_back.name = &"Back"
	_back.key_hint = "Esc"
	_back.height = LevelEditorWidgets.BAR_SIZE
	_back.icon_size = 12.0
	_back.look = LevelEditorButton.Look.INK
	_back.theme = white
	_back.pressed.connect(close_requested.emit)
	add_child(_back)
	_back.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, roundi(MARGIN)
	)
	_back.offset_top = TOP
	_back.offset_bottom = TOP + LevelEditorWidgets.BAR_SIZE
	_back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_play_note = LevelEditorWidgets.note(PLAY_NOTE)
	_play_note.name = &"PlayNote"
	_play_note.theme = white
	add_child(_play_note)
	_play_note.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE
	)
	_play_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_play_note.offset_top = -PLAY_NOTE_FROM_BOTTOM
	_play_note.offset_bottom = -PLAY_NOTE_FROM_BOTTOM + 16.0
	for shown: Control in [_playing, _back, _play_note]:
		shown.visible = false


## While the name is typed it has a line of the design's width and no pencil beside it.
func _show_naming(is_naming: bool) -> void:
	_name.expand_to_text_length = not is_naming
	_name.custom_minimum_size.x = NAME_EDIT_WIDTH if is_naming else NAME_MIN_WIDTH
	_rename.visible = not is_naming
	_name.queue_redraw()


func _corner(
	corner_name: StringName, preset: Control.LayoutPreset, is_vertical: bool, gap: int
) -> BoxContainer:
	var corner: BoxContainer = LevelEditorWidgets.box(is_vertical, gap)
	corner.name = corner_name
	add_child(corner)
	corner.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, roundi(MARGIN))
	match preset:
		Control.PRESET_TOP_RIGHT, Control.PRESET_CENTER_RIGHT:
			corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_:
			pass
	match preset:
		Control.PRESET_BOTTOM_LEFT:
			corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_TOP_RIGHT, Control.PRESET_CENTER_TOP:
			corner.offset_bottom += TOP - corner.offset_top
			corner.offset_top = TOP
		_:
			pass
	return corner


func _bar_button(
	button_name: StringName, icon: StringName, hint: String, asked: Signal
) -> LevelEditorButton:
	var button: LevelEditorButton = LevelEditorWidgets.round_button(
		icon, hint, LevelEditorWidgets.BAR_SIZE, LevelEditorButton.Look.SURFACE
	)
	button.name = button_name
	button.pressed.connect(asked.emit)
	_top_right.add_child(button)
	return button


func _issues_heading(count: int) -> Control:
	var heading: BoxContainer = LevelEditorWidgets.box(false, 6)
	heading.name = &"Heading"
	heading.size_flags_horizontal = Control.SIZE_SHRINK_END
	heading.custom_minimum_size.y = 20.0
	heading.add_child(LevelEditorWidgets.picture(LevelEditorIcons.WARNING, 13.0))
	var text: Label = LevelEditorWidgets.label(
		"%d %s to fix before playing" % [count, "issue" if count == 1 else "issues"]
	)
	text.add_theme_font_size_override(&"font_size", LevelEditorLook.NOTE_SIZE)
	heading.add_child(text)
	return heading


func _refresh_status() -> void:
	_unsaved.visible = not _is_saved
	if not _save_failure.is_empty():
		_status.text = "Not saved: %s" % _save_failure
	elif not _is_saved:
		_status.text = "Unsaved changes"
	elif _file_name.is_empty():
		_status.text = "Not saved yet"
	elif not _shown_issues.is_empty():
		_status.text = "Saved, not playable yet"
	else:
		_status.text = "Saved · %s" % _file_name


## The dot on the Save button that says there are changes not saved.
func _draw_unsaved() -> void:
	var centre: Vector2 = _unsaved.size * 0.5
	_unsaved.draw_circle(centre, UNSAVED_DOT * 0.5, surface, true, -1.0, true)
	_unsaved.draw_circle(
		centre,
		UNSAVED_DOT * 0.5 - LevelEditorLook.OUTLINE,
		LevelEditorLook.REMOVE,
		true,
		-1.0,
		true
	)


## Puts the options to the left of the picked tool's button, their tops a little below
## its top, or halfway down the screen for a tool with a whole picker.
func _place_options() -> void:
	if options == null or _tools == null:
		return
	options.reset_size()
	var right: float = _tools.position.x - (PICKER_GAP if _are_options_centred else OPTIONS_GAP)
	var top: float = (size.y - options.size.y) * 0.5
	var button: Control = null
	if _picked_tool >= 0 and _picked_tool + 1 < _tools.get_child_count():
		button = _tools.get_child(_picked_tool + 1) as Control
	if button != null and not _are_options_centred:
		top = _tools.position.y + button.position.y + OPTIONS_DROP
	options.position = Vector2(right - options.size.x, top).round()


## Options stand against the tools: each is as wide as its words, its right side in line.
func _on_option_added(option: Node) -> void:
	var control: Control = option as Control
	if control != null:
		control.size_flags_horizontal = Control.SIZE_SHRINK_END


func _on_name_submitted(text: String) -> void:
	if _name.has_focus():
		_name.release_focus()  # leaving the line is what renames
	else:
		name_changed.emit(text.strip_edges())


func _shortcut_hint(verb: String, what: String, shortcut: String) -> String:
	if what.is_empty():
		return "%s (%s)" % [verb, shortcut]
	return "%s: %s (%s)" % [verb, what.to_lower(), shortcut]
