class_name NotebookMovesConfig
extends EditableConfig
## The table of how the notebooks of the menu give way to each other: whatever would be in the
## way of a cover leaves before it turns, and comes back when it is done. FRONT-02, CODE-04.

## The height of the screen the places were picked on.
@export var designed_height: float = 874.0
@export var places: Array[NotebookPlaces] = []
@export var changes: Array[NotebookChange] = []

@export_group("Coming in")
## How far under their places the notebooks wait before they first come in, and how fast they are
## pulled there.
@export_range(0.0, 600.0, 1.0, "suffix:px") var wait_below: float = 230.0
@export_range(0.5, 30.0, 0.01) var come_in_rate: float = 4.26
## 1 brings them straight to their places; less, and they bounce a little past them first.
@export_range(0.1, 1.0, 0.01) var come_in_damping: float = 0.68

@export_group("Finger")
## A finger that moves less than this taps.
@export_range(0.0, 40.0, 0.5) var tap_reach: float = 6.0
## How far or how fast, per second, a closed notebook is pulled up to open.
@export var pull_open: Vector2 = Vector2(40.0, 500.0)
## How far or how fast an open one is pulled down to close.
@export var pull_closed: Vector2 = Vector2(90.0, 900.0)
## How much of the finger's way a notebook follows where it does not want to go: an open one
## pulled up, a closed one pulled down.
@export var held_back: Vector2 = Vector2(0.15, 0.25)
## How long it takes to go back when it was not pulled enough.
@export_range(0.05, 3.0, 0.05) var return_time: float = 0.6

@export_group("Reduced motion")
## How long a page takes to fade out, and the next to fade in.
@export_range(0.01, 1.0, 0.01) var fade_time: float = 0.15


## Returns the places of [param notebook], or null.
func get_places(notebook: StringName) -> NotebookPlaces:
	for own: NotebookPlaces in places:
		if own.notebook == notebook:
			return own
	return null


## Returns the change between two pages. Between two that have none, the one from the landing
## page, or null.
func get_change(from: StringName, to: StringName, landing: StringName) -> NotebookChange:
	var from_landing: NotebookChange = null
	for change: NotebookChange in changes:
		if change.to == to and change.from == from:
			return change
		if change.to == to and change.from == landing:
			from_landing = change
	return from_landing
