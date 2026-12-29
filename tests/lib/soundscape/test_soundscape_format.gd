extends GdUnitTestSuite
## SoundscapeFormat: a soundscape is written as a text a person can write by hand and read
## back, and one that is not a soundscape is refused with a reason. SND-01, ARC-36.

const MUSIC: String = '{"kind": "music", "instrument": "harp", "chords": [[0, 7]]}'
const RECORDING: String = '{"kind": "recording", "track": "garden_wind"}'

var _format := SoundscapeFormat.new(SoundscapeStore.RECORDINGS, SoundscapeStore.INSTRUMENTS)


func test_a_soundscape_reads_back_as_it_was_written() -> void:
	var first: Soundscape = _format.parse(_file("%s, %s" % [RECORDING, MUSIC])).value
	first.resource_name = "Night"
	first.volume = 0.3
	first.layers[0].volume = 0.7
	(first.layers[1] as MusicLayer).chords = [[0, 4, 9], [-5, 2]]
	(first.layers[1] as MusicLayer).seconds_per_chord = 21.0

	var read: Parsed = _format.parse(_format.to_text(first))

	assert_str(read.error).is_empty()
	var soundscape: Soundscape = read.value
	assert_str(soundscape.resource_name).is_equal("Night")
	assert_float(soundscape.volume).is_equal_approx(0.3, 0.0001)
	var recording: RecordingLayer = soundscape.layers[0]
	assert_str(recording.track).is_equal("garden_wind")
	assert_float(recording.volume).is_equal_approx(0.7, 0.0001)
	var music: MusicLayer = soundscape.layers[1]
	assert_str(music.instrument).is_equal("harp")
	assert_float(music.seconds_per_chord).is_equal_approx(21.0, 0.0001)
	assert_array(music.chords).is_equal(
		[PackedInt32Array([0, 4, 9]), PackedInt32Array([-5, 2])] as Array[PackedInt32Array]
	)


func test_a_soundscape_with_no_layers_is_silence() -> void:
	var read: Parsed = _format.parse('{"version": 1}')

	assert_str(read.error).is_empty()
	var soundscape: Soundscape = read.value
	assert_array(soundscape.layers).is_empty()


@warning_ignore("unused_parameter")
func test_a_file_with_a_mistake_is_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		['{"version": 2}', "version"],
		['{"version": 1, "loudness": 1}', "only"],
		['{"version": 1, "volume": 3}', "volume is between"],
		['{"version": 1, "layers": {}}', "layers is a list"],
		[_file("7"), "layer 1 is an object"],
		[_file('{"kind": "drum"}'), "layer 1: kind"],
		[_file('%s, {"kind": "recording", "track": "nothing"}' % RECORDING), "layer 2: there is"],
		[_file('{"kind": "recording", "track": "../secret"}'), "track is a name"],
		[_file('{"kind": "recording", "track": "garden_wind", "pan": 1}'), "pan"],
		[_file('{"kind": "music", "instrument": "horn", "chords": [[0]]}'), "no instrument"],
		[_file('{"kind": "music", "instrument": "harp"}'), "at least one chord"],
		[_file('{"kind": "music", "instrument": "harp", "chords": [[]]}'), "a chord is"],
		[_file('{"kind": "music", "instrument": "harp", "chords": [[0.5]]}'), "a chord is"],
		[_file('{"kind": "music", "instrument": "harp", "chords": [[99]]}'), "a chord is"],
	]
) -> void:
	var read: Parsed = _format.parse(text)

	assert_object(read.value).is_null()
	assert_str(read.error).contains(reason)


func _file(layers: String) -> String:
	return '{"version": 1, "layers": [%s]}' % layers
