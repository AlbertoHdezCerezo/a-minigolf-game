class_name BallAudio
extends Node
## The ball's sounds: a roll while it rolls on the ground, a knock on a wall hit, a thud on a
## landing and the putter's swing on a shot. It asks what the ball's material sounds like
## against what the ball touches, picks the tone for how fast they meet, and tells one of its
## players; how a sound starts, follows and dies away is the player's work. BALL-06, ARC-09.

## The putter's hits on the ball, by the shot's speed.
@export var swing: MaterialContactSoundTones
## What the ball is made of and how it moves: the ball's own source.
@export var source: ContactSoundSource

## The body the ball rolls on and the ball's contact with it, made anew only when the body
## changes: a source added to a body later is seen once the ball touches another body.
var _ground: Object
var _ground_contact: SoundContact

@onready var _roll: ContactSoundPlayer = %Roll
@onready var _knock: ContactSoundPlayer = %Knock
@onready var _thud: ContactSoundPlayer = %Thud
@onready var _swing: ContactSoundPlayer = %Swing


## Keeps the roll on how fast the ball moves over `ground`, the body it stands on. Called
## every physics step the ball is on the ground.
func roll_on(ground: Object) -> void:
	if ground != _ground or _ground_contact == null:
		_ground = ground
		_ground_contact = _contact_with(ground)
	var sounds: MaterialContactSounds = _ground_contact.get_sounds()
	if sounds == null or sounds.roll == null:
		_roll.follow(null, 0.0, false)  # no roll on this ground: the last one dies away
		return
	var contact_speed: float = _ground_contact.get_speed()
	_roll.follow(
		sounds.roll.sound_at(contact_speed),
		sounds.roll.strength_at(contact_speed),
		sounds.roll.is_heard_at(contact_speed)
	)


## The ball is off the ground: the roll plays on over a hop and dies away in a flight.
## Called every physics step the ball is in the air.
func leave_ground() -> void:
	_roll.release()


## Plays the knock of the wall hit. Connected to the ball's `wall_hit`.
func play_knock(collision: Collision3D) -> void:
	var sounds: MaterialContactSounds = _contact_with(collision.collider).get_sounds()
	if sounds != null:
		_burst(_knock, sounds.knock, collision.speed)


## Plays the thud of the landing. Connected to the ball's `landed`.
func play_thud(collision: Collision3D) -> void:
	var sounds: MaterialContactSounds = _contact_with(collision.collider).get_sounds()
	if sounds != null:
		_burst(_thud, sounds.thud, collision.speed)


## Plays the putter's hit on the ball. Connected to the ball's `shot_taken`.
func play_swing(velocity: Vector3) -> void:
	_burst(_swing, swing, velocity.length())


## The ball's contact with `body`.
func _contact_with(body: Object) -> SoundContact:
	return SoundContact.new(source, ContactSoundSource.of(body))


## Bursts the tone of `tones` for a contact at `contact_speed`, if one sounds at that speed.
func _burst(
	player: ContactSoundPlayer, tones: MaterialContactSoundTones, contact_speed: float
) -> void:
	if tones != null and tones.is_heard_at(contact_speed):
		player.burst(tones.sound_at(contact_speed), tones.strength_at(contact_speed))
