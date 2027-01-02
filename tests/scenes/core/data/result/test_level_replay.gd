extends GdUnitTestSuite
## LevelReplay: the shots of a level, in order, and the hole they were played on. It can
## be kept only while it is quick to save. RULE-09, SAVE-01, ARC-41.


func test_a_replay_says_which_hole_it_was_played_on() -> void:
	assert_str(LevelReplay.new("abc").hole_fingerprint).is_equal("abc")


func test_it_counts_the_places_of_the_ball_in_all_its_shots() -> void:
	var replay := LevelReplay.new("abc")
	replay.shots = [_shot(3), _shot(0), _shot(2)]

	assert_int(replay.point_count()).is_equal(5)


func test_a_copy_has_the_same_shots_and_grows_apart() -> void:
	var replay := LevelReplay.new("abc")
	replay.shots = [_shot(1)]

	var copy: LevelReplay = replay.copy()
	replay.shots.append(_shot(1))

	assert_str(copy.hole_fingerprint).is_equal("abc")
	assert_array(copy.shots).is_equal([replay.shots[0]])


func test_a_replay_of_few_shots_can_be_kept() -> void:
	assert_bool(_replay(LevelReplay.MAX_SHOTS, 1).can_be_kept()).is_true()


func test_a_replay_of_too_many_shots_cannot() -> void:
	assert_bool(_replay(LevelReplay.MAX_SHOTS + 1, 1).can_be_kept()).is_false()


func test_a_replay_of_too_many_places_cannot() -> void:
	assert_bool(_replay(2, LevelReplay.MAX_POINTS / 2 + 1).can_be_kept()).is_false()


func _replay(shots: int, points_each: int) -> LevelReplay:
	var replay := LevelReplay.new("abc")
	for number: int in shots:
		replay.shots.append(_shot(points_each))
	return replay


func _shot(points: int) -> ShotRecording:
	var shot := ShotRecording.new()
	for index: int in points:
		shot.add_point(index, Vector3.ZERO)
	return shot
