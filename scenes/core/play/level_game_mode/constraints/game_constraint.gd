@abstract class_name GameConstraint
extends RefCounted
## One limit a level is played under: broken or not, close or not, and how it shows. What a broken
## constraint costs is the level's word. Each kind of constraint extends this and brings its icon
## and its text, so whoever shows limits shows a new kind too. RULE-03, RULE-07, ARC-26.

## Whether [param state] breaks this constraint.
@abstract func is_broken(state: LevelGameState) -> bool

## Whether the player should feel it coming in [param state].
@abstract func is_close(state: LevelGameState) -> bool

## Returns what stands for its kind, drawn in white: whoever shows it tints it.
@abstract func icon() -> Texture2D

## Returns how it stands in [param state], for a player to read: 2/5.
@abstract func text(state: LevelGameState) -> String

## Returns the longest it ever reads, so whoever shows it keeps the room.
@abstract func longest_text() -> String

## Returns the translation key of what ran out when it is broken (FRONT-05).
@abstract func broken_text() -> String


## Whether it is close in [param state] and gets closer by itself, whatever the player does.
## It changes together with [method is_close].
func is_running_out(_state: LevelGameState) -> bool:
	return false
