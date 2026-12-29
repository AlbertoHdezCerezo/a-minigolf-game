class_name RecordingLayerPlayer
extends SoundscapeLayerPlayer
## Plays a [RecordingLayer] round and round on two players that take turns: one starts while
## the other ends, so that nothing jumps. The engine's own loop is not used: on the web it
## clicks where it closes. SND-01, ARC-36.

## The bus the recordings of nature play on.
const BUS: StringName = &"Nature"

var _layer: RecordingLayer
## The two players: the one that started last is the first.
var _players: Array[AudioStreamPlayer] = []


func _init(layer: RecordingLayer) -> void:
	_layer = layer


## How loud a recording of [param length] seconds is [param position] seconds into it, from 0
## to 1, when it rises and falls over [param overlap] seconds. The end of one and the start of
## the next are together as loud as one alone.
static func share_at(position: float, length: float, overlap: float) -> float:
	var edge: float = minf(position, length - position)
	return sin(clampf(edge / overlap, 0.0, 1.0) * PI / 2.0)


func _ready() -> void:
	var recording: AudioStream = _layer.load_recording()
	if recording == null:
		push_error(_layer.get_problem())
		set_process(false)
		return
	for index: int in 2:
		var player := AudioStreamPlayer.new()
		player.stream = recording
		player.bus = BUS
		player.volume_linear = 0.0
		add_child(player)
		_players.append(player)
	_players[0].play()


func _process(_delta: float) -> void:
	var length: float = _players[0].stream.get_length()
	# One that overlapped itself by more than half would need a third player.
	var overlap: float = minf(_layer.overlap_seconds, length / 2.0)
	var is_ending: bool = _players[0].get_playback_position() >= length - overlap
	if is_ending or not _players[0].playing:
		_players.reverse()
		_players[0].play()
	for player: AudioStreamPlayer in _players:
		if player.playing:
			var share: float = share_at(player.get_playback_position(), length, overlap)
			player.volume_linear = loudness * _layer.volume * share
