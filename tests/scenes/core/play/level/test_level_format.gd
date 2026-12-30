extends GdUnitTestSuite
## LevelFormat: a level is written as readable JSON and read back the same, with what it leaves
## out as in a new level; every part an environment can have goes through the file; a text that
## breaks the format is refused whole, with a reason. LVL-06, LVL-07, LVL-08, LVL-09, LVL-10,
## MODE-04.

const DUSK: String = """{
	"version": 1,
	"name": "Stair at dusk",
	"hole": "tower_stair",
	"difficulty": 4,
	"par": 4,
	"target_seconds": 45,
	"biome": "garden_at_dusk",
	"locked": true,
	"environment": { "wind": { "direction_degrees": 90, "strength": 0.6 } },
	"mode": { "title": "Five shots", "constraints": [{ "kind": "shot_limit", "shots": 5 }] }
}
"""
const PLAIN: String = '{ "version": 1, "hole": "tower_stair" }'
const WITH: String = '{ "version": 1, "hole": "tower_stair", %s }'
const TOLERANCE: float = 0.0001

var _format := LevelFormat.new()


func test_a_level_file_is_read() -> void:
	var level: Level = _format.parse(DUSK).value

	assert_str(level.name).is_equal("Stair at dusk")
	assert_str(level.hole).is_equal("tower_stair")
	assert_int(level.difficulty).is_equal(4)
	assert_int(level.par).is_equal(4)
	assert_float(level.target_seconds).is_equal_approx(45.0, TOLERANCE)
	assert_str(level.biome).is_equal("garden_at_dusk")
	assert_bool(level.is_locked).is_true()
	assert_float(level.environment.wind.direction_degrees).is_equal_approx(90.0, TOLERANCE)
	assert_float(level.environment.wind.strength).is_equal_approx(0.6, TOLERANCE)
	assert_object(level.environment.sun).is_null()
	assert_str(level.mode.title).is_equal("Five shots")
	var limit: ShotLimit = level.mode.constraints[0]
	assert_int(limit.shots).is_equal(5)


func test_what_a_file_leaves_out_is_as_in_a_new_level() -> void:
	var level: Level = _format.parse(PLAIN).value

	assert_str(level.name).is_empty()
	assert_int(level.difficulty).is_equal(1)
	assert_int(level.par).is_equal(Level.new().par)
	assert_float(level.target_seconds).is_equal_approx(Level.new().target_seconds, TOLERANCE)
	assert_str(level.biome).is_empty()
	assert_bool(level.is_locked).is_false()
	assert_object(level.environment).is_null()
	assert_object(level.mode.rules[0]).is_instanceof(HoleOutRule)
	assert_array(level.mode.constraints).is_empty()


func test_a_level_reads_back_as_it_was_written(
	text: String, _test_parameters := [[DUSK], [PLAIN]]
) -> void:
	var written: String = _format.to_text(_format.parse(text).value)

	assert_str(_format.to_text(_format.parse(written).value)).is_equal(written)
	assert_str(written).contains('"hole": "tower_stair"')


func test_every_part_of_an_environment_goes_through_the_file() -> void:
	for name: StringName in LevelEnvironmentConfig.PARTS:
		var level: Level = _format.parse(PLAIN).value
		level.environment = LevelEnvironmentConfig.new()
		var part: EditableConfig = LevelEnvironmentConfig.PARTS[name].new()
		var setting: String = ConfigValues.settings_of(part)[0]["name"]
		part.set(setting, 1.0)
		level.environment.set(name, part)

		var read: Level = _format.parse(_format.to_text(level)).value

		var read_part: EditableConfig = read.environment.get(name)
		assert_dict(ConfigValues.of(read_part)).is_equal(ConfigValues.of(part))


func test_a_broken_text_is_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		["{", "Not JSON"],
		['{ "version": 2, "hole": "a" }', "version 1"],
		['{ "version": 1 }', "hole is the id"],
		['{ "version": 1, "hole": "../a" }', "hole is the id"],
		[WITH % '"birdie": 3', "A level holds only"],
		[WITH % '"par": 0', "par is a whole number"],
		[WITH % '"par": 2.5', "par is a whole number"],
		[WITH % '"target_seconds": 0', "target_seconds is a number"],
		[WITH % '"target_seconds": "20"', "target_seconds is a number"],
		[WITH % '"name": 4', "name is a text"],
		[WITH % ('"name": "%s"' % "a".repeat(65)), "at most 64"],
		[WITH % '"difficulty": 0', "from 1 to 5"],
		[WITH % '"difficulty": 6', "from 1 to 5"],
		[WITH % '"difficulty": 2.5', "whole number"],
		[WITH % '"difficulty": "hard"', "whole number"],
		[WITH % '"biome": "Dusk"', "biome is the id"],
		[WITH % '"locked": 1', "true or false"],
		[WITH % '"environment": 3', "environment is an object"],
		[WITH % '"environment": { "snow": {} }', "holds only sun, wind"],
		[WITH % '"environment": { "wind": 3 }', "wind is an object"],
		[WITH % '"environment": { "wind": { "strength": 9 } }', "wind: strength is between"],
		[WITH % '"environment": { "wind": { "gusts": 1 } }', 'no setting "gusts"'],
		[WITH % '"mode": 3', "mode: it is an object"],
		[WITH % '"mode": { "rules": [] }', "mode: rules is a list"],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)
