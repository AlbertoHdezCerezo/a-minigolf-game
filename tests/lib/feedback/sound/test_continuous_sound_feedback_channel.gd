extends GdUnitTestSuite
## ContinuousSoundFeedbackChannel: a channel played cues of a body made of a material with a
## sound for a contact that goes on, checked by what its player is made to play. ARC-18,
## ARC-09.

var _ball: RigidBody3D
var _wall: StaticBody3D
var _roll: ContactSound
var _feedback_channel: ContinuousSoundFeedbackChannel


func before_test() -> void:
	_roll = _sound(true)
	var sounds: MaterialContactSounds = MaterialContactSounds.new()
	sounds.roll = _tones(_roll)
	var material: SoundMaterial = SoundMaterial.new()
	material.default_contacts = sounds
	_ball = auto_free(RigidBody3D.new())
	var source: ContactSoundSource = ContactSoundSource.new()
	source.material = material
	_ball.add_child(source)
	add_child(_ball)
	_wall = auto_free(StaticBody3D.new())
	add_child(_wall)
	_feedback_channel = auto_free(ContinuousSoundFeedbackChannel.new())
	add_child(_feedback_channel)


func test_a_contact_is_followed_at_the_speed_the_two_rub_at_not_the_cues() -> void:
	_ball.linear_velocity = Vector3.RIGHT * 2.0

	_feedback_channel.play(_cue_at(0.0))

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.FOLLOWING)
	assert_object(_player().sound).is_same(_roll)


func test_stopping_lets_the_sound_play_on_and_die_away() -> void:
	_ball.linear_velocity = Vector3.RIGHT * 2.0
	_feedback_channel.play(_cue_at(0.0))

	_feedback_channel.stop()

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.CONTACT_LOST)


func test_another_body_touched_is_followed_with_the_sound_against_it() -> void:
	var on_metal: ContactSound = _sound(true)
	var metal: SoundMaterial = SoundMaterial.new()
	var sounds: MaterialContactSounds = MaterialContactSounds.new()
	sounds.roll = _tones(on_metal)
	ContactSoundSource.of(_ball).material.contacts[metal] = sounds
	var rail: StaticBody3D = auto_free(StaticBody3D.new())
	var source: ContactSoundSource = ContactSoundSource.new()
	source.material = metal
	rail.add_child(source)
	add_child(rail)
	_ball.linear_velocity = Vector3.RIGHT * 2.0
	_feedback_channel.play(_cue_at(0.0))
	var feedback_cue: FeedbackCue = _cue_at(0.0)
	feedback_cue.other = rail

	_feedback_channel.play(feedback_cue)

	assert_object(_player().sound).is_same(on_metal)


func test_another_subject_is_followed_with_its_own_sound() -> void:
	var of_the_puck: ContactSound = _sound(true)
	var sounds: MaterialContactSounds = MaterialContactSounds.new()
	sounds.roll = _tones(of_the_puck)
	var source: ContactSoundSource = ContactSoundSource.new()
	source.material = SoundMaterial.new()
	source.material.default_contacts = sounds
	var puck: RigidBody3D = auto_free(RigidBody3D.new())
	puck.add_child(source)
	add_child(puck)
	puck.linear_velocity = Vector3.RIGHT * 2.0
	_ball.linear_velocity = Vector3.RIGHT * 2.0
	_feedback_channel.play(_cue_at(0.0))
	var feedback_cue: FeedbackCue = _cue_at(0.0)
	feedback_cue.subject = puck

	_feedback_channel.play(feedback_cue)

	assert_object(_player().sound).is_same(of_the_puck)


func test_set_tones_play_whatever_is_touched() -> void:
	var hum: ContactSound = _sound(true)
	_feedback_channel.tones = _tones(hum)
	_ball.linear_velocity = Vector3.RIGHT * 2.0

	_feedback_channel.play(_cue_at(0.0))

	assert_object(_player().sound).is_same(hum)


func test_with_set_tones_what_touches_nothing_is_followed_at_the_cues_speed() -> void:
	_feedback_channel.tones = _tones(_sound(false))
	var feedback_cue: FeedbackCue = _cue_at(2.0)
	feedback_cue.subject = auto_free(Node3D.new())
	feedback_cue.other = null

	_feedback_channel.play(feedback_cue)

	assert_int(_player().state).is_equal(ContactSoundPlayer.State.FOLLOWING)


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
