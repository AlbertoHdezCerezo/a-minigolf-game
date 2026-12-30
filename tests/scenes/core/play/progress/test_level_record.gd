extends GdUnitTestSuite
## LevelRecord: it keeps the three best results, highest score first, then fewest shots, then
## shortest time; one like another goes after it, and a failed level gives none. It knows a score
## that beats them all. SAVE-02, RULE-08.

var _record: LevelRecord


func before_test() -> void:
	_record = LevelRecord.new()


func test_the_highest_score_goes_first_whatever_its_shots() -> void:
	_add(1, 5.0, 1700)
	_add(3, 50.0, 1900)

	assert_array(_kept()).is_equal([[3, 50.0], [1, 5.0]])


func test_a_result_from_before_there_were_scores_goes_last() -> void:
	_add(1, 5.0)
	_add(9, 90.0, 100)

	assert_array(_kept()).is_equal([[9, 90.0], [1, 5.0]])


func test_only_a_higher_score_beats_the_best(
	score: int, is_beaten: bool, _test_parameters := [[1201, true], [1200, false], [900, false]]
) -> void:
	_add(2, 10.0, 1200)

	assert_bool(_record.is_beaten_by(LevelResult.new(2, 10.0, true, score))).is_equal(is_beaten)


func test_a_first_score_beats_nothing() -> void:
	var result := LevelResult.new(2, 10.0, true, 1200)
	assert_bool(_record.is_beaten_by(result)).is_false()

	_add(2, 10.0)

	assert_bool(_record.is_beaten_by(result)).is_false()


func test_equal_scores_go_from_fewest_shots_and_then_from_the_shortest_time() -> void:
	_add(3, 10.0)
	_add(2, 30.0)
	_add(2, 20.0)

	assert_array(_kept()).is_equal([[2, 20.0], [2, 30.0], [3, 10.0]])


func test_a_fourth_result_pushes_the_worst_one_out() -> void:
	_add(3, 10.0)
	_add(4, 10.0)
	_add(5, 10.0)
	_add(2, 10.0)

	assert_array(_kept()).is_equal([[2, 10.0], [3, 10.0], [4, 10.0]])


func test_a_result_worse_than_three_others_is_not_kept() -> void:
	_add(1, 10.0)
	_add(2, 10.0)
	_add(3, 10.0)
	_add(4, 10.0)

	assert_array(_kept()).is_equal([[1, 10.0], [2, 10.0], [3, 10.0]])


func test_a_result_like_another_goes_after_it() -> void:
	var first := LevelResult.new(2, 10.0, true)
	var second := LevelResult.new(2, 10.0, true)
	_record.add(first)
	_record.add(second)

	assert_object(_record.best[0]).is_same(first)
	assert_object(_record.best[1]).is_same(second)


func test_a_failed_level_gives_no_result() -> void:
	_record.add(LevelResult.new(1, 1.0, false))

	assert_array(_record.best).is_empty()


func _add(shots: int, seconds: float, score: int = 0) -> void:
	_record.add(LevelResult.new(shots, seconds, true, score))


func _kept() -> Array:
	return _record.best.map(
		func(result: LevelResult) -> Array: return [result.shots, result.seconds]
	)
