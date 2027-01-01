class_name NotebookMovesConfig
extends EditableConfig
## Where the notebooks of the menu lie and how they give way to each other. Both follow from the
## place a notebook has in the stack, never from which one it is. One more needs no move of its own.
## It makes the stack higher, so what may need another value is [member step], and the hint and the
## level over the stack.
## Whatever would be in the way of a cover leaves before it turns, and comes back when it is done.
## Heights are design pixels down the screen, and moves a wait and a time in seconds.
## FRONT-01, FRONT-02, CODE-04.

@export_group("Places")
## The height of the screen the places were picked on.
@export var designed_height: float = 874.0
## From the top of a notebook to the top of the next one over it.
@export_range(0.0, 200.0, 1.0, "suffix:px") var step: float = 82.0
## Where the last one lies, closed at the foot of the screen. The others lie over it, step by step.
@export var last_closed: float = 806.0
## Where the first one lies when it is open, and where it peeps out over another that is.
@export var first_open: float = 74.0
@export var first_over: float = 67.0
## Where they are off the screen.
@export var off_screen: float = 940.0

@export_group("Opening one")
## The others leave, so that nothing is in the way of its cover.
@export var step_aside: Vector2 = Vector2(0.0, 0.6)
@export var rise: Vector2 = Vector2(0.1, 1.2)
@export var turn_open: Vector2 = Vector2(1.0, 1.3)
## The others come back to the edges of the screen.
@export var peep_out: Vector2 = Vector2(2.1, 1.0)
## How much later it all begins when another one has to close first.
@export_range(0.0, 3.0, 0.05) var after_closing: float = 0.8

@export_group("Closing one")
@export var turn_closed: Vector2 = Vector2(0.15, 1.05)
## How much later it all begins for one that has others over the top of the screen: they have a
## long way to go.
@export_range(0.0, 3.0, 0.05) var after_the_upper: float = 0.35
## It goes back to its place, or off the screen to give way to the one that opens.
@export var sink: Vector2 = Vector2(0.95, 1.1)
@export var make_way: Vector2 = Vector2(1.0, 0.9)
## The others come back to their places.
@export var gather: Vector2 = Vector2(1.3, 1.0)

@export_group("All of them")
@export var go_away: Vector2 = Vector2(0.0, 0.9)
@export var come_back: Vector2 = Vector2(0.1, 1.0)
## How much later each one comes back than the one before it.
@export_range(0.0, 1.0, 0.01) var stagger: float = 0.15

@export_group("Coming in")
## How fast the notebooks are pulled to their places.
@export_range(0.5, 30.0, 0.01) var come_in_rate: float = 4.26
## 1 brings them straight to their places; less, and they bounce a little past them first.
@export_range(0.1, 1.0, 0.01) var come_in_damping: float = 0.68
## How much later each one comes in than the one before it.
@export_range(0.0, 2.0, 0.01) var come_in_step: float = 0.32

@export_group("Back from a level")
## How much later it all begins when the player leaves a level half-way: the sheet of its pause
## goes away first, and nothing moves for a moment.
@export_range(0.0, 3.0, 0.05) var after_pause: float = 0.75
## How the notebook already open half-way up rises, and how the leaf over its page turns: as one
## that opens, after a short rest with its page blank. The others come back as the leaf comes down.
@export var rise_from_result: Vector2 = Vector2(0.4, 1.2)
@export var turn_leaf: Vector2 = Vector2(0.9, 1.3)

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


## Returns where the notebook at [param index] of [param count] lies closed, at the foot of the
## screen.
func get_closed_height(index: int, count: int) -> float:
	return last_closed - (count - 1 - index) * step


## Returns how far under their places [param count] notebooks wait before they first come in: the
## highest is just off the screen.
func get_wait_below(count: int) -> float:
	return off_screen - get_closed_height(0, count)


## Returns where the notebook at [param index] lies open.
func get_open_height(index: int) -> float:
	return first_open + index * step


## Returns where the notebook at [param index] of [param count] peeps out while the one at
## [param open] is open: over it if it comes before, and at the foot if it comes after.
func get_peep_height(index: int, open: int, count: int) -> float:
	return first_over + index * step if index < open else get_closed_height(index, count)
