extends GdUnitTestSuite
## The players of the layers: a recording starts again before it ends, and both kinds play on
## the bus of their channel at the volume they are given. SND-01, ARC-36.


## A second of silence, that overlaps itself for longer than it lasts.
class ShortLayer:
	extends RecordingLayer

	func _init() -> void:
		overlap_seconds = 2.0

	func load_recording() -> AudioStream:
		var sound := AudioStreamWAV.new()
		sound.mix_rate = 8000
		var silence: PackedByteArray = []
		silence.resize(8000)
		sound.data = silence
		return sound


func test_the_end_of_a_recording_and_its_next_start_are_as_loud_as_one() -> void:
	var ending: float = RecordingLayerPlayer.share_at(23.5, 24.0, 2.0)
	var starting: float = RecordingLayerPlayer.share_at(1.5, 24.0, 2.0)

	assert_float(RecordingLayerPlayer.share_at(12.0, 24.0, 2.0)).is_equal_approx(1.0, 0.0001)
	assert_float(RecordingLayerPlayer.share_at(0.0, 24.0, 2.0)).is_equal_approx(0.0, 0.0001)
	assert_float(ending * ending + starting * starting).is_equal_approx(1.0, 0.0001)


func test_a_recording_starts_again_before_it_ends() -> void:
	var layer: RecordingLayer = _garden().layers[0]
	var player: SoundscapeLayerPlayer = _play(layer)
	var players: Array[AudioStreamPlayer] = _players(player)
	players[0].seek(players[0].stream.get_length() - layer.overlap_seconds / 2.0)

	# Two at once: the one that ends and the one that starts.
	var is_overlapping: bool = await _comes_true(
		func() -> bool: return players[0].playing and players[1].playing
	)

	assert_bool(is_overlapping).is_true()


func test_a_recording_shorter_than_its_overlap_takes_turns_at_its_middle() -> void:
	var players: Array[AudioStreamPlayer] = _players(_play(ShortLayer.new()))
	players[0].seek(0.6)

	var is_next_playing: bool = await _comes_true(func() -> bool: return players[1].playing)

	assert_bool(is_next_playing).is_true()
	assert_bool(players[0].playing).is_true()


func test_a_recording_that_ran_out_starts_again() -> void:
	var players: Array[AudioStreamPlayer] = _players(_play(ShortLayer.new()))
	players[0].stop()

	var is_next_playing: bool = await _comes_true(func() -> bool: return players[1].playing)

	assert_bool(is_next_playing).is_true()


func test_music_with_no_instrument_says_so_and_plays_nothing() -> void:
	var layer := MusicLayer.new()
	layer.chords = [PackedInt32Array([0])]
	layer.instrument = &"horn"
	layer.folder = SoundscapeStore.INSTRUMENTS
	var player: SoundscapeLayerPlayer = auto_free(layer.new_player())

	await (
		assert_error(func() -> void: add_child(player))
		. is_push_error('there is no instrument "horn".')
	)
	await get_tree().process_frame

	assert_int(player.get_child_count()).is_equal(0)


func test_a_recording_plays_on_the_bus_of_nature() -> void:
	var player: SoundscapeLayerPlayer = _play(_garden().layers[0])

	assert_str(_players(player)[0].bus).is_equal("Nature")


func test_the_music_plays_on_its_bus_at_the_volume_it_is_given() -> void:
	var layer: MusicLayer = _garden().layers[1]
	var player: SoundscapeLayerPlayer = _play(layer)
	player.loudness = 0.5

	await get_tree().process_frame
	await get_tree().process_frame

	var voices: Array[AudioStreamPlayer] = _players(player)
	assert_int(voices.size()).is_equal(MusicScore.TONES_PER_CHORD)
	assert_str(voices[0].bus).is_equal("Music")
	assert_float(voices[0].volume_linear).is_equal_approx(0.5 * layer.volume, 0.0001)


func _garden() -> Soundscape:
	return Soundscape.store.load_from("res://resources/core/soundscapes/garden_at_dusk.json").value


func _play(layer: SoundscapeLayer) -> SoundscapeLayerPlayer:
	var player: SoundscapeLayerPlayer = auto_free(layer.new_player())
	add_child(player)
	return player


func _players(player: SoundscapeLayerPlayer) -> Array[AudioStreamPlayer]:
	var players: Array[AudioStreamPlayer] = []
	players.assign(player.get_children())
	return players


## Whether [param condition] is true within a few seconds.
func _comes_true(condition: Callable) -> bool:
	var give_up_at: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < give_up_at:
		if condition.call():
			return true
		await get_tree().process_frame
	return false
