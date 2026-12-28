class_name NotebookPlaces
extends Resource
## Where a notebook of the menu can be: how far down the screen its top is, in design pixels.
## FRONT-01, FRONT-02.

enum Place {
	## At the foot of the screen, closed, on the landing page.
	STACKED,
	## Up, with its page in sight.
	OPEN,
	## Peeping out over the other, which is open.
	ABOVE,
	## Peeping out at the foot, under the other, which is open.
	BELOW,
	## Off the screen.
	AWAY,
}

## Whose places these are.
@export var notebook: StringName
@export var stacked: float = 0.0
@export var open: float = 0.0
@export var above: float = 0.0
@export var below: float = 0.0
@export var away: float = 0.0
## How far down from its top a tap closes it when it is open. 0: a tap never does.
@export var head: float = 0.0


## Returns how far down the screen [param place] is.
func get_height(place: Place) -> float:
	match place:
		Place.OPEN:
			return open
		Place.ABOVE:
			return above
		Place.BELOW:
			return below
		Place.AWAY:
			return away
		_:
			return stacked
