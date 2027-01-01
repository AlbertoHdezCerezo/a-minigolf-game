class_name NoteFeedbackChannel
extends FeedbackChannel
## Plays the note of a NoteFeedbackCue on an Instrument, the one the music uses. Notes ring on over
## each other, so several make a chord. It answers no other cue. ARC-18, ARC-36.

## The most notes at once. One more takes the place of the first.
const MAX_VOICES: int = 16
## How long the notes take to die away when it stops: cut off, they click.
const DIES_AWAY: float = 0.08

## The folder of its instrument.
@export_dir var instrument: String
## How loud its loudest note is.
@export_range(0.0, 1.0, 0.01) var volume: float = 0.7
## The bus it plays on.
@export var bus: StringName = ContactSoundPlayer.BUS

var _instrument: Instrument
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _dying: Tween


func _ready() -> void:
	_instrument = Instrument.new(instrument)
	if not _instrument.is_playable():
		push_error("%s has no instrument in '%s'." % [get_path(), instrument])
		return
	for index: int in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = bus
		add_child(voice)
		_voices.append(voice)


func _play(feedback_cue: FeedbackCue, _strength: float) -> void:
	if not feedback_cue is NoteFeedbackCue or _voices.is_empty():
		return
	if _dying and _dying.is_running():
		_dying.kill()
		_silence()
	var cue: NoteFeedbackCue = feedback_cue
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % MAX_VOICES
	_instrument.tune(voice, MusicNote.new(0.0, cue.pitch, cue.volume, false))
	voice.volume_linear = volume * cue.volume
	voice.play()


func _stop() -> void:
	if _dying:
		_dying.kill()
	_dying = create_tween().set_parallel()
	for voice: AudioStreamPlayer in _voices:
		_dying.tween_property(voice, ^"volume_linear", 0.0, DIES_AWAY)
	_dying.chain().tween_callback(_silence)


func _silence() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
