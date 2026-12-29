class_name ContinuousSoundFeedbackChannel
extends FeedbackChannel
## A sound that goes on while the cue's subject touches something, on a player of its own:
## what the two sound like rubbing, as their materials say, following how fast they rub,
## which their sound sources tell. Playing it every step keeps it going; stopping it lets it
## die away. How fast is loud is the materials' to say, so this channel needs no speeds.
## With set tones it also follows something that moves and touches nothing, at the cue's speed.
## ARC-18, ARC-09.

## Tones to play whatever is touched. Without them the channel asks the two materials for
## those of a contact that goes on.
@export var tones: MaterialContactSoundTones

## The two in contact and the contact itself, made anew only when one of them changes: a
## source added to a body later is heard once another body is touched.
var _subject: Node3D
var _other: Object
var _contact: SoundContact
var _player: ContactSoundPlayer = ContactSoundPlayer.new()


func _init() -> void:
	_player.name = &"Player"
	add_child(_player)


func _play(feedback_cue: FeedbackCue, _strength: float) -> void:
	var contact_speed: float = feedback_cue.speed
	if tones == null or feedback_cue.other != null:
		_follow_contact_of(feedback_cue)
		if _contact == null:
			return
		contact_speed = _contact.get_speed()
	var heard: MaterialContactSoundTones = _tones_of(_contact)
	if heard == null:
		_player.follow(null, 0.0, false)  # no such sound against this body: the last dies away
		return
	_player.follow(
		heard.sound_at(contact_speed),
		heard.strength_at(contact_speed),
		heard.is_heard_at(contact_speed)
	)


func _stop() -> void:
	_player.release()


func _follow_contact_of(feedback_cue: FeedbackCue) -> void:
	var is_same_pair: bool = feedback_cue.subject == _subject and feedback_cue.other == _other
	if is_same_pair and _contact != null:
		return
	_subject = feedback_cue.subject
	_other = feedback_cue.other
	_contact = SoundContact.between(_subject, _other)


## The tones of a contact that goes on: the set ones, or the two materials' own. Null when
## the pair has none.
func _tones_of(contact: SoundContact) -> MaterialContactSoundTones:
	if tones != null:
		return tones
	var sounds: MaterialContactSounds = contact.get_sounds()
	return null if sounds == null else sounds.roll
