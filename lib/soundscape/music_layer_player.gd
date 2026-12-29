class_name MusicLayerPlayer
extends SoundscapeLayerPlayer
## Plays a [MusicLayer]: what its [MusicScore] asks for, each sound on a voice of its own that
## is used again once it is over. ARC-36.

## The bus the music plays on.
const BUS: StringName = &"Music"
## The most sounds at once. One more is left out: nobody hears it among so many.
const MAX_VOICES: int = 32

var _layer: MusicLayer
var _score: MusicScore
var _instrument: Instrument
var _voices: Array[Voice] = []


func _init(layer: MusicLayer) -> void:
	_layer = layer
	_score = MusicScore.new(layer)
	_instrument = layer.load_instrument()


func _ready() -> void:
	if not _instrument.is_playable():
		push_error(_layer.get_problem())
		set_process(false)


func _process(delta: float) -> void:
	_score.advance(delta)
	var note: MusicNote = _score.take_due()
	while note != null:
		_play(note)
		note = _score.take_due()
	for voice: Voice in _voices:
		voice.volume_linear = _volume_of(voice)


func _play(note: MusicNote) -> void:
	var voice: Voice = _free_voice()
	if voice == null:
		return
	_instrument.tune(voice, note)
	voice.note_volume = note.volume
	voice.volume_linear = _volume_of(voice)
	voice.play()


func _volume_of(voice: Voice) -> float:
	return loudness * _layer.volume * voice.note_volume


## A voice that plays nothing, or null when all of them play.
func _free_voice() -> Voice:
	for voice: Voice in _voices:
		if not voice.playing:
			return voice
	if _voices.size() >= MAX_VOICES:
		return null
	var added := Voice.new()
	added.bus = BUS
	add_child(added)
	_voices.append(added)
	return added


## Plays one note at a time.
class Voice:
	extends AudioStreamPlayer
	## How loud its note is next to the others, from 0 to 1.
	var note_volume: float = 0.0
