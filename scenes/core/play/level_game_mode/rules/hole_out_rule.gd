class_name HoleOutRule
extends GameRule
## Satisfied when the ball is holed. RULE-02.


func is_satisfied(state: LevelGameState) -> bool:
	return state.status == LevelGameState.Status.HOLED
