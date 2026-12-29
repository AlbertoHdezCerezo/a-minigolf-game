class_name ContactSoundPlayer
extends Node
## Plays one ContactSound at a time and moves between its states at the sound's pace: a
## burst plays to its end; a followed sound goes with the contact's strength, plays on
## through a short loss of contact, and dies away. Not positional. ARC-09.

enum State {
	## Nothing plays.
	SILENT,
	## A continuous sound moves to the volume and pitch the contact's strength asks for.
	FOLLOWING,
	## Contact was just lost: the sound plays on for a moment, then dies away.
	CONTACT_LOST,
	## One burst plays to its end.
	BURST,
}

## A sound quieter than this, from 0 to 1, is off.
const SILENT_BELOW: float = 0.0005
## The bus the sounds of the game play on (ARC-36).
const BUS: StringName = &"Effects"

## What the player is doing.
var state: State = State.SILENT
## The sound it plays, or played last.
var sound: ContactSound

var _player: AudioStreamPlayer
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## How strong the followed contact is, from 0 to 1, and whether it sounds at all.
var _strength: float = 0.0
var _is_heard: bool = false
## How loud the continuous sound is now, from 0 to 1.
var _volume: float = 0.0
## Whether the followed sound has started since it was last silent.
var _has_played: bool = false
## How long contact has been lost.
var _lost_for: float = 0.0


func _ready() -> void:
	# Made here, not with the player: one freed before it enters the tree would leave it behind.
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	add_child(_player)


func _process(delta: float) -> void:
	match state:
		State.FOLLOWING:
			_fade_volume_towards(_target_volume(), delta)
		State.CONTACT_LOST:
			_lost_for += delta
			if _lost_for > sound.contact_lost_time:
				_fade_volume_towards(0.0, delta)
		State.BURST:
			if not _player.playing:
				state = State.SILENT


## Plays `one_shot` once, as loud and as high as a contact of `strength` (0 to 1) asks
## for. Cuts what was playing. A null sound plays nothing.
func burst(one_shot: ContactSound, strength: float) -> void:
	if one_shot == null or one_shot.track == null:
		return
	if one_shot.is_continuous:
		push_error("A continuous sound is followed, not burst: %s" % get_path())
		return
	sound = one_shot
	_volume = 0.0
	_player.stream = one_shot.track
	_player.volume_db = one_shot.volume_db_at(strength)
	_player.pitch_scale = one_shot.pitch_at(strength) * _vary_pitch(one_shot.pitch_variation)
	_player.play()
	state = State.BURST


## Keeps the continuous `loop` on a contact of `strength` (0 to 1). `is_heard` false means
## in contact but too slow to sound: it dies away. Call it every step the contact lasts. A
## sound that is no loop plays once, and again only after it went silent.
func follow(loop: ContactSound, strength: float, is_heard: bool = true) -> void:
	if loop == null or loop.track == null or not is_heard:
		_is_heard = false
		if state == State.CONTACT_LOST:
			state = State.FOLLOWING  # back in contact, but silent: dies away at once
		return
	if _player.stream != loop.track:
		_player.stop()
		_player.stream = loop.track
		_has_played = false
	sound = loop
	_strength = strength
	_is_heard = true
	state = State.FOLLOWING


## Contact is lost: a followed sound plays on for a moment, then dies away.
func release() -> void:
	if state == State.FOLLOWING:
		_lost_for = 0.0
		state = State.CONTACT_LOST


## Seeds the bursts' random pitch, so a check hears the same thing every time.
func set_seed(value: int) -> void:
	_random.seed = value


## How loud the continuous sound is now, from 0 to 1.
func get_volume() -> float:
	return _volume


## The pitch the sound plays at now.
func get_pitch() -> float:
	return _player.pitch_scale


## The volume a burst plays at, in decibels.
func get_burst_volume_db() -> float:
	return _player.volume_db


## The volume the followed sound should have now, from 0 to 1.
func _target_volume() -> float:
	return db_to_linear(sound.volume_db_at(_strength)) if _is_heard else 0.0


## Moves the volume one frame's step towards `target_volume`, and the pitch with it; goes
## silent once a fade to nothing gets there.
func _fade_volume_towards(target_volume: float, delta: float) -> void:
	_volume = _next_volume(target_volume, delta)
	if target_volume <= 0.0 and _volume < SILENT_BELOW:
		_go_silent()
		return
	if _volume <= 0.0:
		return
	_player.volume_db = linear_to_db(_volume)
	var pitch: float = sound.pitch_at(_strength)
	if not _player.playing:
		if sound.is_continuous or not _has_played:
			_has_played = true
			_player.pitch_scale = pitch
			_player.play()
		return
	var pitch_range: float = absf(sound.pitch_max - sound.pitch_min)
	var pitch_step: float = pitch_range * delta / maxf(sound.fade_in_time, 0.001)
	_player.pitch_scale = move_toward(_player.pitch_scale, pitch, pitch_step)


## Rises steadily over the fade-in time; falls by a share of what is left each moment, so a
## quiet sound trails off as slowly as a loud one.
func _next_volume(target_volume: float, delta: float) -> float:
	if target_volume >= _volume:
		return move_toward(_volume, target_volume, delta / maxf(sound.fade_in_time, 0.001))
	var share_left: float = exp(-delta / maxf(sound.fade_out_time, 0.001))
	return target_volume + (_volume - target_volume) * share_left


func _go_silent() -> void:
	_volume = 0.0
	_has_played = false
	_player.stop()
	state = State.SILENT


## A pitch factor a little above or below 1.
func _vary_pitch(variation: float) -> float:
	return 1.0 + _random.randf_range(-1.0, 1.0) * variation
