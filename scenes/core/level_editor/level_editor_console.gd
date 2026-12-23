class_name LevelEditorConsole
extends BoxContainer
## The editor's console: a line to type a command in, with the reply to the last one above
## it. It is not part of the editor's design, so it is put away until its key asks for it.
## It only passes the line on; the editor's loop runs it.

## The person typed [param line] and pressed Enter.
signal line_entered(line: String)

const WIDTH: float = 300.0
## How many lines of a reply show.
const REPLY_LINES: int = 8

var _reply: Label
var _line: LineEdit


func _init() -> void:
	vertical = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_reply = LevelEditorWidgets.note("")
	_reply.name = &"Reply"
	_reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reply.max_lines_visible = REPLY_LINES
	_reply.custom_minimum_size.x = WIDTH
	_reply.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reply)
	_line = LevelEditorWidgets.field("Type a command: help")
	_line.name = &"Line"
	_line.tooltip_text = "Edit the level in words. Enter runs the line."
	_line.focus_exited.connect(_on_line_left)
	_line.custom_minimum_size.x = WIDTH
	_line.keep_editing_on_text_submit = true
	_line.text_submitted.connect(_on_text_submitted)
	add_child(_line)


## Shows the console with its line ready to type on, or puts it away.
func toggle_console() -> void:
	if visible:
		close_console()
	else:
		visible = true
		_line.grab_focus()


func close_console() -> void:
	visible = false
	if _line != null:
		_line.release_focus()


## Shows [param reply], what the last command answered.
func show_reply(reply: String) -> void:
	_reply.text = reply


func _on_text_submitted(text: String) -> void:
	_line.clear()
	if not text.strip_edges().is_empty():
		line_entered.emit(text)


## An empty console that is left is put away: Esc leaves the line.
func _on_line_left() -> void:
	if _line.text.is_empty() and _reply.text.is_empty():
		visible = false
