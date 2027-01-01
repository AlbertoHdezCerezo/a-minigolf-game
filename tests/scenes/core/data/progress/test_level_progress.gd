extends GdUnitTestSuite
## LevelProgress: it takes a replay along only while it is quick to save. SAVE-01, ARC-32.


func test_a_replay_of_few_shots_is_taken_along() -> void:
	assert_bool(LevelProgress.can_take(_replay(LevelProgress.MAX_REPLAY_SHOTS, 1))).is_true()


func test_a_replay_of_too_many_shots_is_not() -> void:
	assert_bool(LevelProgress.can_take(_replay(LevelProgress.MAX_REPLAY_SHOTS + 1, 1))).is_false()


func test_a_replay_of_too_many_places_is_not() -> void:
	var replay: LevelReplay = _replay(2, LevelProgress.MAX_REPLAY_POINTS / 2 + 1)

	assert_bool(LevelProgress.can_take(replay)).is_false()


func _replay(shots: int, points_each: int) -> LevelReplay:
	var replay := LevelReplay.new("abc")
	for number: int in shots:
		var shot := ShotRecording.new()
		for index: int in points_each:
			shot.add_point(index, Vector3.ZERO)
		replay.shots.append(shot)
	return replay
