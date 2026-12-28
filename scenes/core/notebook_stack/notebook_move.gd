class_name NotebookMove
extends Resource
## One thing a notebook does as the menu goes from a page to another: it goes to a place, or its
## cover turns. Times are seconds. FRONT-02.

## What moves.
enum Part { HEIGHT, COVER }

## Whose.
@export var notebook: StringName
@export var part: Part = Part.HEIGHT
## Where it goes, when it is the notebook that moves.
@export var place: NotebookPlaces.Place = NotebookPlaces.Place.STACKED
## Whether the cover ends behind the pages, when it is the cover that turns.
@export var is_turned: bool = false
## How long after the change begins it starts, and how long it takes.
@export_range(0.0, 10.0, 0.05) var wait: float = 0.0
@export_range(0.05, 10.0, 0.05) var time: float = 1.0
