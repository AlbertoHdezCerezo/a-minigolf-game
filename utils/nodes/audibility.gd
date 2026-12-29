class_name Audibility
extends Node
## Says whether the player can hear the game: not while it is in the background, and in a
## browser not before the first touch, click or key. A browser holds back all sound until then
## and lets go of it at once, so what starts earlier would be heard in one burst. SND-04.

## The player can hear the game again, or no longer.
signal changed(is_audible: bool)

## What ends a touch, a click or a key in a browser: only then does it let a page sound.
const _GESTURES: PackedStringArray = ["pointerup", "keyup"]

## Whether the player can hear the game now.
var is_audible: bool:
	get:
		return _has_begun and not _is_in_background

var _has_begun: bool = not OS.has_feature("web")
var _is_in_background: bool = false
## The page in the browser, and what it calls. The browser does not keep them: this does.
var _document: JavaScriptObject
var _on_gesture: JavaScriptObject
var _on_visibility: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_document = JavaScriptBridge.get_interface("document")
	_on_gesture = JavaScriptBridge.create_callback(_on_document_gesture)
	_on_visibility = JavaScriptBridge.create_callback(_on_document_visibility_changed)
	for gesture: String in _GESTURES:
		# Heard on its way down to the canvas, which may keep it for itself.
		_document.call(&"addEventListener", gesture, _on_gesture, true)
	# The engine does not say when a page is hidden, and draws no frame while it is.
	_document.call(&"addEventListener", "visibilitychange", _on_visibility)


func _exit_tree() -> void:
	if _document == null:
		return
	for gesture: String in _GESTURES:
		_document.call(&"removeEventListener", gesture, _on_gesture, true)
	_document.call(&"removeEventListener", "visibilitychange", _on_visibility)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_update(_has_begun, true)
		NOTIFICATION_APPLICATION_RESUMED:
			_update(_has_begun, false)


func _update(has_begun: bool, is_in_background: bool) -> void:
	var was_audible: bool = is_audible
	_has_begun = has_begun
	_is_in_background = is_in_background
	if is_audible != was_audible:
		changed.emit(is_audible)


func _on_document_gesture(_arguments: Array) -> void:
	_update(true, _is_in_background)


func _on_document_visibility_changed(_arguments: Array) -> void:
	var is_hidden: bool = _document.get(&"hidden")
	_update(_has_begun, is_hidden)
