class_name LevelGameMode
extends RefCounted
## What a level is played as: a title, a description, the rules that complete it and the
## constraints that limit it. A new one is completed by holing out, and has no limits.
## RULE-01, RULE-03, RULE-06, ARC-26.
##
## [codeblock]
## var mode := LevelGameMode.new()
## mode.title = "Hole out in five shots"
## mode.constraints = [ShotLimit.new(5)]
## level_game_loop.start({LevelGameLoop.HOLE: hole, LevelGameLoop.MODE: mode})
## [/codeblock]

## Its name, as its author wrote it.
var title: String
## What it asks for, as its author wrote it.
var description: String
## What completes the level, once all of them are satisfied.
var rules: Array[GameRule] = [HoleOutRule.new()]
## The limits the level is played under.
var constraints: Array[GameConstraint] = []


## Whether [param state] satisfies every rule.
func is_completed_by(state: LevelGameState) -> bool:
	for rule: GameRule in rules:
		if not rule.is_satisfied(state):
			return false
	return true


## The constraints that [param state] breaks.
func broken_constraints(state: LevelGameState) -> Array[GameConstraint]:
	var broken: Array[GameConstraint] = []
	for constraint: GameConstraint in constraints:
		if constraint.is_broken(state):
			broken.append(constraint)
	return broken
