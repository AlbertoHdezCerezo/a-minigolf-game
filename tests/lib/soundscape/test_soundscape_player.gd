extends GdUnitTestSuite
## SoundscapePlayer: one soundscape fades into another, the same one goes on, and what has
## faded out is gone. SND-03, ARC-36.


## A layer that plays nothing and keeps the player it made.
class SilentLayer:
	extends SoundscapeLayer
	var player: SilentLayerPlayer
	var made: int = 0

	func new_player() -> SoundscapeLayerPlayer:
		made += 1
		player = SilentLayerPlayer.new()
		return player

	func get_problem() -> String:
		return ""


class SilentLayerPlayer:
	extends SoundscapeLayerPlayer


var _player: SoundscapePlayer
var _garden: SilentLayer
var _harbour: SilentLayer


func before_test() -> void:
	_garden = SilentLayer.new()
	_harbour = SilentLayer.new()
	_player = auto_free(SoundscapePlayer.new())
	_player.fade_seconds = 2.0
	add_child(_player)
	# The tests move the time themselves.
	_player.set_process(false)


func test_it_fades_in_to_the_volume_of_the_soundscape() -> void:
	_player.play(_soundscape(&"garden", _garden))
	assert_float(_garden.player.loudness).is_equal(0.0)

	_wait(1.0)
	assert_float(_garden.player.loudness).is_between(0.1, 0.49)

	_wait(1.0)
	assert_float(_garden.player.loudness).is_equal_approx(0.5, 0.0001)


func test_one_fades_into_another_and_is_gone() -> void:
	_player.play(_soundscape(&"garden", _garden))
	_wait(2.0)

	_player.play(_soundscape(&"harbour", _harbour))
	_wait(1.0)
	assert_float(_garden.player.loudness).is_between(0.1, 0.49)
	assert_float(_harbour.player.loudness).is_between(0.1, 0.49)

	_wait(1.0)
	assert_float(_harbour.player.loudness).is_equal_approx(0.5, 0.0001)
	assert_bool(_garden.player.get_parent().is_queued_for_deletion()).is_true()


func test_the_same_file_read_again_goes_on() -> void:
	_player.play(_soundscape(&"garden", _garden))
	_wait(2.0)

	_player.play(_soundscape(&"garden", _harbour))
	_wait(1.0)

	assert_int(_harbour.made).is_equal(0)
	assert_float(_garden.player.loudness).is_equal_approx(0.5, 0.0001)


func test_one_asked_for_again_while_it_fades_out_comes_back() -> void:
	var garden: Soundscape = _soundscape(&"garden", _garden)
	_player.play(garden)
	_wait(2.0)
	_player.play(_soundscape(&"harbour", _harbour))
	_wait(1.0)

	_player.play(garden)
	_wait(2.0)

	assert_int(_garden.made).is_equal(1)
	assert_float(_garden.player.loudness).is_equal_approx(0.5, 0.0001)


func test_nothing_fades_into_silence() -> void:
	_player.play(_soundscape(&"garden", _garden))
	_wait(2.0)

	_player.play(null)
	_wait(2.0)

	assert_bool(_garden.player.get_parent().is_queued_for_deletion()).is_true()


func _soundscape(id: StringName, layer: SoundscapeLayer) -> Soundscape:
	var soundscape := Soundscape.new()
	soundscape.id = id
	soundscape.volume = 0.5
	soundscape.layers = [layer]
	return soundscape


func _wait(seconds: float) -> void:
	_player._process(seconds)
