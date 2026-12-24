class_name UiSearchField
extends UiTextField
## A text field that filters a list: a magnifier in front, and a cross that clears it while
## it holds words. It says text_edited as the words change, not on Enter. Esc clears it
## first, and lets go of the focus when it is already empty. ARC-21.

@onready var _magnifier: TextureRect = %Magnifier
@onready var _clear: UiIconButton = %Clear


func _ready() -> void:
	super()
	_clear.pressed.connect(_on_clear_pressed)


func _cancel() -> void:
	if text.is_empty():
		super()
	else:
		_clear_words()


## A search is fainter than a field that holds a name: it is not the thing being edited.
func _underline_role() -> StringName:
	return UiThemeConfig.INK_FAINT


func _show() -> void:
	super()
	if not is_node_ready():
		return
	_magnifier.self_modulate = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	_clear.visible = not text.is_empty()


func _on_clear_pressed() -> void:
	_clear_words()
	_line.grab_focus()


func _clear_words() -> void:
	text = ""
	# Cleared is what Esc now goes back to.
	_text_before = ""
	text_edited.emit("")
