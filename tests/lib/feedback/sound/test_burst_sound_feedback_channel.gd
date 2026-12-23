extends GdUnitTestSuite
## BurstSoundFeedbackChannel: a channel played cues of a body made of a material with a knock
## and no thud, checked by what its player is made to play. ARC-18, ARC-09.

var _ball: RigidBody3D
var _wall: StaticBody3D
var _knock: ContactSound
var _feedback_channel: BurstSoundFeedbackChannel


func before_test() -> void:
	_knock = _sound(false)
	var sounds: MaterialContactSounds = MaterialContactSounds.new()
	sounds.knock = _tones(_knock)
	var material: SoundMaterial = SoundMaterial.new()
	material.default_contacts = sounds
	_ball = auto_free(RigidBody3D.new())
	var source: ContactSoundSource = ContactSoundSource.new()
	source.material = material
	_ball.add_child(source)
	add_child(_ball)
	_wall = auto_free(StaticBody3D.new())
	add_child(_wall)
	_feedback_channel = auto_free(BurstSoundFeedbackChannel.new())
	add_child(_feedback_channel)


func test_a_cue_bursts_the_chosen_sound_of_the_two_that_met() -> void:
	_feedback_channel.sound = BurstSoundFeedbackChannel.Sound.KNOCK

	_feedback_channel.play(_cue_at(2.0))

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.BURST)
	assert_object(_player().sound).is_same(_knock)


func test_a_cue_too_slow_to_be_heard_plays_nothing() -> void:
	_feedback_channel.play(_cue_at(0.5))

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.SILENT)


func test_a_sound_the_materials_do_not_have_plays_nothing() -> void:
	_feedback_channel.sound = BurstSoundFeedbackChannel.Sound.THUD

	_feedback_channel.play(_cue_at(2.0))

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.SILENT)


func test_set_tones_play_whatever_was_touched() -> void:
	var swing: ContactSound = _sound(false)
	_feedback_channel.sound = BurstSoundFeedbackChannel.Sound.THUD
	_feedback_channel.tones = _tones(swing)
	var feedback_cue: FeedbackCue = _cue_at(2.0)
	feedback_cue.other = null

	_feedback_channel.play(feedback_cue)

	assert_object(_player().sound).is_same(swing)


func test_a_subject_with_no_sound_source_plays_nothing() -> void:
	var feedback_cue: FeedbackCue = _cue_at(2.0)
	feedback_cue.subject = auto_free(Node3D.new())

	_feedback_channel.play(feedback_cue)

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.SILENT)


func _player() -> ContactSoundPlayer:
	return _feedback_channel.get_node(^"Player")


## A cue of a contact of the ball with the wall at `speed`.
func _cue_at(speed: float) -> FeedbackCue:
	var feedback_cue: FeedbackCue = FeedbackCue.new()
	feedback_cue.subject = _ball
	feedback_cue.other = _wall
	feedback_cue.speed = speed
	return feedback_cue


func _sound(is_continuous: bool) -> ContactSound:
	var sound: ContactSound = ContactSound.new()
	sound.track = AudioStreamWAV.new()
	sound.is_continuous = is_continuous
	return sound


## Tones with one sound, heard from 1 m/s.
func _tones(sound: ContactSound) -> MaterialContactSoundTones:
	var tones: MaterialContactSoundTones = MaterialContactSoundTones.new()
	tones.sounds = [sound]
	tones.min_contact_speed = 1.0
	return tones
