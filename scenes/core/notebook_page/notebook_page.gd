class_name NotebookPage
extends Node3D
## What lies on the page of a notebook of the menu. The NotebookStack tells it when to come and
## when to leave, and it says when it leads back. Its X, if it has one, does. A page with more on
## it extends this one. FRONT-02, ARC-31.

## It leads back to the landing page.
signal close_requested
## A finger is at [param at] on it, or has left it: its notebook leans to it.
signal touched(at: Vector2)
signal let_go

## The sticker that leads back.
@export var close: PaperSticker
## How far down from the top of its notebook a tap closes it. 0: a tap never does.
@export_range(0.0, 300.0, 1.0, "suffix:px") var head: float = 0.0

## Whether nothing moves by itself.
var is_motion_reduced: bool = false

## Everything on it that can be pressed.
var _stickers: Array[PaperSticker] = []


func _ready() -> void:
	for sticker: PaperSticker in find_children("*", "PaperSticker", true, false):
		_stickers.append(sticker)
	if close:
		close.is_enabled = false
		close.pressed.connect(close_requested.emit)


## Fits it to a notebook that lies [param _open_height] down the screen when it is open.
func fit_to(_open_height: float) -> void:
	pass


## Its notebook opens, [param _later] seconds later than usual when another has to close first.
## [param _is_from_level] says that the player comes back from a level.
func come(_later: float, _is_from_level: bool) -> void:
	if close:
		close.is_enabled = true


## Its notebook closes, or drops away when [param _is_to_level].
func leave(_is_to_level: bool) -> void:
	if close:
		close.is_enabled = false


## Is at once where it was going.
func arrive() -> void:
	pass


## A mouse is at [param at], or nowhere on it: [constant Vector2.INF]. Its stickers answer.
func hover(at: Vector2) -> void:
	for sticker: PaperSticker in _stickers:
		sticker.hover(at)


## Moves it by [param _delta] seconds.
func step(_delta: float) -> void:
	pass


## Whether anything on it is on its way in or out.
func is_moving() -> bool:
	return false
