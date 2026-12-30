class_name LevelListing
extends Resource
## A level as Single Hole offers it: its name, the biome it is played in, how the player stands
## with it and their best results. FRONT-04, MODE-04, SAVE-02.

enum State {
	## Open, and not played yet.
	NEW,
	PLAYED,
	## To be completed in the Journey first.
	LOCKED,
}

@export var name: String
## The id of its biome.
@export var biome: StringName
@export var state: State = State.NEW
## Its best results, the best first: the shots, and the seconds.
@export var best: Array[Vector2i] = []


## Whether it can be played.
func is_open() -> bool:
	return state != State.LOCKED
