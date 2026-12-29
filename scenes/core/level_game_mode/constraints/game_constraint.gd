@abstract class_name GameConstraint
extends RefCounted
## One limit a level is played under: broken or not, and nothing else. What a broken constraint
## costs is the level's word. Each kind of constraint extends this. RULE-03, ARC-26.

## Whether [param state] breaks this constraint.
@abstract func is_broken(state: LevelGameState) -> bool
