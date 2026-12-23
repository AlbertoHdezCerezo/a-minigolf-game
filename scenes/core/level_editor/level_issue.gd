class_name LevelIssue
extends RefCounted
## One thing wrong with a level, as LevelChecks found it: what kind of problem it is, a
## sentence a person can read, and the tiles it is about.

## The level has no tee.
const NO_TEE: StringName = &"no_tee"
## The level has more than one tee.
const SEVERAL_TEES: StringName = &"several_tees"
## The level has no cup.
const NO_CUP: StringName = &"no_cup"
## The level has more than one cup.
const SEVERAL_CUPS: StringName = &"several_cups"
## A tile names an id the tileset does not have.
const UNKNOWN_TILE: StringName = &"unknown_tile"
## Two tiles cover the same cell of the same layer.
const OVERLAP: StringName = &"overlap"
## A flexible ramp does not join a free side of tiles at both ends.
const LOOSE_RAMP: StringName = &"loose_ramp"
## The ball cannot get from the tee to the cup.
const CUP_UNREACHABLE: StringName = &"cup_unreachable"
## Tiles the ball cannot get to from the tee.
const CUT_OFF: StringName = &"cut_off"

## What kind of problem this is: one of the constants above.
var kind: StringName
## The problem in one short sentence, for a person.
var message: String
## The tiles the problem is about: x and y are a tile's cell, z is its layer. Sorted by
## layer, then y, then x. Empty when the problem is about no tile.
var cells: Array[Vector3i] = []


func _init(issue_kind: StringName = &"", text: String = "", tiles: Array[Vector3i] = []) -> void:
	kind = issue_kind
	message = text
	cells = tiles
