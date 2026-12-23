class_name BurstSoundFeedbackChannel
extends FeedbackChannel
## One sound for a cue, played once on a player of its own: what the cue's subject sounds
## like against what it touched, as their materials say, as loud as the two met fast. How
## fast is loud is the materials' to say, so this channel needs no speeds. ARC-18, ARC-09.

## The sounds a pair of materials has for a contact that happens once.
enum Sound {
	## The subject hits the other as a wall.
	KNOCK,
	## The subject lands on the other.
	THUD,
}

## Which of the pair's sounds to play. It means nothing once `tones` is set.
@export var sound: Sound = Sound.KNOCK
## Tones to play whatever was touched, such as a putter's swing. Without them the channel
## asks the two materials for theirs.
@export var tones: MaterialContactSoundTones

var _player: ContactSoundPlayer = ContactSoundPlayer.new()


func _init() -> void:
	_player.name = &"Player"
	add_child(_player)


func _play(feedback_cue: FeedbackCue, _strength: float) -> void:
	var heard: MaterialContactSoundTones = _tones_for(feedback_cue)
	if heard != null and heard.is_heard_at(feedback_cue.speed):
		_player.burst(heard.sound_at(feedback_cue.speed), heard.strength_at(feedback_cue.speed))


## The tones for the cue: the set ones, or those of the two materials that met. Null when
## the pair has none.
func _tones_for(feedback_cue: FeedbackCue) -> MaterialContactSoundTones:
	if tones != null:
		return tones
	var contact: SoundContact = SoundContact.between(feedback_cue.subject, feedback_cue.other)
	var sounds: MaterialContactSounds = null if contact == null else contact.get_sounds()
	if sounds == null:
		return null
	return sounds.knock if sound == Sound.KNOCK else sounds.thud
