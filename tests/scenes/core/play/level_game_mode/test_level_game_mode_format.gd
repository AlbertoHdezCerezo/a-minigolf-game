extends GdUnitTestSuite
## LevelGameModeFormat: every rule and constraint is written by its kind and read back the same,
## what is left out is as in a new mode, and what is broken, or would end a level before its
## first shot, is refused with a reason. LVL-07, RULE-04, RULE-06.

const MODE: String = """{
	"title": "Quick five",
	"description": "Hole out in five shots and a minute.",
	"rules": [{ "kind": "hole_out" }],
	"constraints": [
		{ "kind": "shot_limit", "shots": 5 },
		{ "kind": "time_limit", "seconds": 60.5 }
	]
}
"""
const LIMITS: String = '{ "constraints": [%s] }'


## A kind of rule the format does not know.
class UnknownRule:
	extends GameRule

	func is_satisfied(_state: LevelGameState) -> bool:
		return true


## A kind of constraint the format does not know.
class UnknownConstraint:
	extends GameConstraint

	func is_broken(_state: LevelGameState) -> bool:
		return false

	func text(_state: LevelGameState) -> String:
		return ""

	func longest_text() -> String:
		return ""

	func broken_text() -> String:
		return ""

	func is_close(_state: LevelGameState) -> bool:
		return false

	func icon() -> Texture2D:
		return null


var _format := LevelGameModeFormat.new()


func test_a_mode_reads_back_as_it_was_written() -> void:
	var written: LevelGameMode = _format.parse(MODE).value

	var mode: LevelGameMode = _written_and_read(written).value

	assert_str(mode.title).is_equal("Quick five")
	assert_str(mode.description).is_equal("Hole out in five shots and a minute.")
	assert_int(mode.rules.size()).is_equal(1)
	assert_object(mode.rules[0]).is_instanceof(HoleOutRule)
	var shot_limit: ShotLimit = mode.constraints[0]
	assert_int(shot_limit.shots).is_equal(5)
	var time_limit: TimeLimit = mode.constraints[1]
	assert_float(time_limit.seconds).is_equal_approx(60.5, 0.001)


func test_a_mode_that_leaves_all_out_is_to_hole_out_without_limits() -> void:
	var mode: LevelGameMode = _format.parse("{}").value

	assert_int(mode.rules.size()).is_equal(1)
	assert_object(mode.rules[0]).is_instanceof(HoleOutRule)
	assert_array(mode.constraints).is_empty()


func test_a_kind_it_does_not_know_is_not_written_as_one_that_reads() -> void:
	var with_rule := LevelGameMode.new()
	with_rule.rules = [UnknownRule.new()]
	var with_constraint := LevelGameMode.new()
	with_constraint.constraints = [UnknownConstraint.new()]

	assert_that(_written_and_read(with_rule).value).is_null()
	assert_that(_written_and_read(with_constraint).value).is_null()


func test_a_broken_mode_is_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		['{ "par": 3 }', "it holds only"],
		['{ "title": 3 }', "title is a text"],
		['{ "title": "%s" }' % "a".repeat(65), "at most 64"],
		['{ "description": 3 }', "description is a text"],
		['{ "description": "%s" }' % "a".repeat(257), "at most 256"],
		['{ "rules": [] }', "1 to 8 rules"],
		['{ "rules": 3 }', "1 to 8 rules"],
		['{ "rules": [3] }', "a rule holds only its kind"],
		['{ "rules": [{ "kind": 3 }] }', "a rule holds only its kind"],
		['{ "rules": [{ "kind": "hole_out", "shots": 3 }] }', "a rule holds only its kind"],
		['{ "constraints": 3 }', "constraints is a list"],
		[LIMITS % ", ".join(["3", "3", "3", "3", "3", "3", "3", "3", "3"]), "at most 8"],
		[LIMITS % "3", "kind of a constraint"],
		[LIMITS % '{ "kind": "no_walls" }', "kind of a constraint"],
		[LIMITS % '{ "kind": "shot_limit" }', "shot_limit holds only"],
		[LIMITS % '{ "kind": "shot_limit", "shots": 0 }', "from 1"],
		[LIMITS % '{ "kind": "shot_limit", "shots": 1.5 }', "whole number"],
		[LIMITS % '{ "kind": "shot_limit", "shots": 1001 }', "to 1000"],
		[LIMITS % '{ "kind": "shot_limit", "shots": 1, "seconds": 1 }', "holds only shots"],
		[LIMITS % '{ "kind": "time_limit", "seconds": 0 }', "over 0"],
		[LIMITS % '{ "kind": "time_limit", "seconds": -1 }', "over 0"],
		[LIMITS % '{ "kind": "time_limit", "seconds": 3601 }', "up to 3600"],
		[LIMITS % '{ "kind": "time_limit", "seconds": "9" }', "a number"],
		[LIMITS % '{ "kind": "time_limit", "seconds": 9, "shots": 1 }', "holds only seconds"],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)


## Through the text of a file, as a level's mode goes.
func _written_and_read(mode: LevelGameMode) -> Parsed:
	return _format.parse(JSON.stringify(_format.values_of(mode)))
