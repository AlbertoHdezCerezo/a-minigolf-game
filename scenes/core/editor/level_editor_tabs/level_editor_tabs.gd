class_name LevelEditorTabs
extends Control
## The levels open in the editor, each in a tab of a strip over the editor's HUD, with one
## of them shown. It keeps what each tab holds, shows the HUD the name, the file and the
## saved state of the one shown, and moves the HUD down to make room for the strip. A
## press on a tab shows its level; for a new level and for closing one it only asks:
## whoever owns it opens and closes. Before it asks to close a level with changes not
## saved it shows that level and a question: save them, discard them, or cancel. A level
## with no name shows as untitled, and one with changes not saved has a dot, named by its
## tip. It also holds the window of all the levels, which its owner opens. ARC-21, ARC-20.

## Another level is shown, or none is.
signal shown_changed
## The person asked for a new level.
signal new_requested
## The person asked to close [param tab]: after saving it, when it has changes not saved
## and [param is_saved_first], and as it is otherwise.
signal close_requested(tab: LevelEditorTabData, is_saved_first: bool)

## What a tab shows for a level with no name.
const UNTITLED: StringName = &"editor.tabs.untitled"
## What the question says of the level it is about, named in the gap.
const NOT_SAVED_WORDS: StringName = &"editor.tabs.changes"

## The colour the editor is over, the sky of the level shown, which picks the inks of the
## strip and of the HUD.
@export var background: Color = Color.BLACK:
	set(value):
		background = value
		_show_background()

## The levels open, from the left.
var _tabs: Array[LevelEditorTabData] = []
## The one shown, or null.
var _shown: LevelEditorTabData
## The one the question is about, or null.
var _asked: LevelEditorTabData

@onready var _hud: LevelEditorHud = %Hud
@onready var _bar: UiRoot = %Bar
@onready var _strip: UiTabStrip = %Strip
@onready var _levels: LevelEditorLevelsWindow = %Levels
@onready var _tooltip: UiTooltip = %Tooltip
@onready var _question: UiWindow = %Question
@onready var _question_words: Label = %Words
@onready var _cancel: UiButton = %Cancel
@onready var _discard: UiButton = %Discard
@onready var _save: UiButton = %Save


func _ready() -> void:
	_bar.settings = _hud.settings
	_show_background()
	_place()
	_strip.resized.connect(_place)
	_strip.picked.connect(_on_strip_picked)
	_strip.close_requested.connect(_on_strip_close_requested)
	_strip.new_requested.connect(new_requested.emit)
	_cancel.pressed.connect(_question.close)
	_discard.pressed.connect(_on_answer_pressed.bind(false))
	_save.pressed.connect(_on_answer_pressed.bind(true))
	UiTooltip.connect_all_in(_bar, _tooltip)
	get_tree().node_added.connect(_on_tree_node_added)
	show_changes()


## Returns the HUD under the strip.
func get_hud() -> LevelEditorHud:
	return _hud


## Returns the window that lists every level.
func get_levels_window() -> LevelEditorLevelsWindow:
	return _levels


## Returns the levels open, from the left.
func get_open_tabs() -> Array[LevelEditorTabData]:
	return _tabs


## Returns the level shown, or null when none is open.
func get_shown() -> LevelEditorTabData:
	return _shown


## Opens [param tab] after the others and shows it. A level whose file is already open
## is not opened twice: its tab is shown instead.
func open(tab: LevelEditorTabData) -> void:
	var opened: LevelEditorTabData = tab
	for other: LevelEditorTabData in _tabs:
		if not tab.file_name.is_empty() and other.file_name == tab.file_name:
			opened = other
			break
	if opened not in _tabs:
		_tabs.append(opened)
	_show_tab(opened)


## Closes [param tab]. When it was the one shown, the one that takes its place is shown,
## or the last one.
func close(tab: LevelEditorTabData) -> void:
	var index: int = _tabs.find(tab)
	if index < 0:
		return
	_tabs.remove_at(index)
	if tab == _asked:
		_question.close()
	if tab != _shown:
		show_changes()
	elif _tabs.is_empty():
		_show_tab(null)
	else:
		_show_tab(_tabs[mini(index, _tabs.size() - 1)])


## Shows the open levels again, after the name, the file or the saved state of one
## changed.
func show_changes() -> void:
	var titles: PackedStringArray = []
	var hints: PackedStringArray = []
	var dotted: PackedInt32Array = []
	for index: int in _tabs.size():
		var tab: LevelEditorTabData = _tabs[index]
		titles.append(tr(UNTITLED) if tab.hole.name.is_empty() else tab.hole.name)
		hints.append(tab.file_name if tab.is_saved else tr(LevelEditorHud.NOT_SAVED))
		if not tab.is_saved:
			dotted.append(index)
	_strip.show_tabs(titles, _tabs.find(_shown), dotted, hints)
	_hud.get_level_name().level_name = "" if _shown == null else _shown.hole.name
	_hud.file_name = "" if _shown == null else _shown.file_name
	_hud.is_saved = _shown == null or _shown.is_saved
	_hud.problem = "" if _shown == null else _shown.problem


func _show_tab(tab: LevelEditorTabData) -> void:
	var is_other: bool = tab != _shown
	_shown = tab
	show_changes()
	if is_other:
		shown_changed.emit()


func _show_background() -> void:
	if not is_node_ready():
		return
	_bar.background = background
	_hud.background = background
	# The card of a window keeps its own colours, so what is on it has the theme for them.
	var card: UiSurfaceConfig = _bar.ui_theme.card
	var on_card: Theme = _bar.theme_over(card.own_background) if card.has_own_colours else null
	for window: UiWindow in [_question, _levels]:
		window.content_theme = on_card


## Puts the strip a large space from the sides of the screen and a small one from its
## top, and the HUD under it.
func _place() -> void:
	var scales: UiScalesConfig = _bar.ui_theme.scales
	_strip.offset_left = scales.space_xl
	_strip.offset_right = -scales.space_xl
	_strip.offset_top = scales.space_sm
	_hud.offset_top = _strip.offset_top + _strip.size.y


## Has the tip name a tab that comes later, and its cross.
func _on_tree_node_added(node: Node) -> void:
	if node is UiPressable and _bar.is_ancestor_of(node):
		_tooltip.follow(node as UiPressable)


func _on_strip_picked(index: int) -> void:
	_show_tab(_tabs[index])


func _on_strip_close_requested(index: int) -> void:
	var tab: LevelEditorTabData = _tabs[index]
	if tab.is_saved:
		close_requested.emit(tab, false)
		return
	_asked = tab
	_show_tab(tab)
	var title: String = _strip.get_tab(index).title
	_question_words.text = tr(NOT_SAVED_WORDS).format({name = title})
	_question.open()


func _on_answer_pressed(is_saved_first: bool) -> void:
	_question.close()
	close_requested.emit(_asked, is_saved_first)
