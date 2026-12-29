@abstract class_name GameRule
extends RefCounted
## One condition a level must meet to be completed: satisfied or not, and nothing else. Each kind
## of rule extends this. RULE-01, ARC-26.

## Whether [param state] meets this rule.
@abstract func is_satisfied(state: LevelGameState) -> bool
