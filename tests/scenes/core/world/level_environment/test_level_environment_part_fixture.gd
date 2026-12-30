extends LevelEnvironmentPart
## A part for the LevelEnvironmentPart spec: it takes the environment's wind settings and
## counts what the base class asks of it.

var refresh_count: int = 0
var leave_out_count: int = 0


func _pick(environment: LevelEnvironmentConfig) -> EditableConfig:
	return environment.wind


func _refresh() -> void:
	refresh_count += 1


func _leave_out() -> void:
	leave_out_count += 1
