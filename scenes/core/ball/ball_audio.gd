class_name BallAudio
extends Node
## The ball's sounds: a roll that plays while the ball rolls on the ground, louder and higher
## the faster it goes and silent in the air, a knock on every wall hit and a thud on every
## landing, louder the harder the impact, and the putter's swing on every shot, a harder one
## the harder the shot. The roll, the knock and the thud are the sounds of the surface
## touched. The players, children named Roll, Knock, Swing and Thud, are not positional: with
## a far orthographic camera, distance means nothing. BALL-06, ARC-09.

## A roll quieter than this, from 0 to 1, is off.
const SILENT: float = 0.0005

## The sounds and their volumes (DBG-01).
@export var config: BallAudioConfig

var _roll: AudioStreamPlayer = AudioStreamPlayer.new()
var _knock: AudioStreamPlayer = AudioStreamPlayer.new()
var _swing: AudioStreamPlayer = AudioStreamPlayer.new()
var _thud: AudioStreamPlayer = AudioStreamPlayer.new()
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
## How loud the roll is now, from 0 to 1, and how loud and high it is to be on the ground:
## it moves towards those, so a sudden change of speed is not a jump in the sound.
var _roll_volume: float = 0.0
var _roll_volume_on_ground: float = 0.0
var _roll_pitch_wanted: float = 1.0
var _is_on_ground: bool = false
## How long the ball has been off the ground; it starts there.
var _time_in_air: float = INF


func _ready() -> void:
	if config == null:
		config = BallAudioConfig.new()
	_add_player(_roll, &"Roll")
	_add_player(_knock, &"Knock")
	_add_player(_swing, &"Swing")
	_add_player(_thud, &"Thud")


func _process(delta: float) -> void:
	_time_in_air = 0.0 if _is_on_ground else _time_in_air + delta
	var is_heard: bool = _time_in_air <= config.roll_air_hold_time
	var step: float = delta / maxf(config.roll_fade_time, 0.001)
	_roll_volume = _fade_towards(_roll_volume_on_ground if is_heard else 0.0, delta)
	if _roll_volume < SILENT:
		_roll_volume = 0.0
		_roll.stop()
		return
	_roll.volume_db = linear_to_db(_roll_volume)
	var pitch_step: float = step * absf(config.roll_pitch_max - config.roll_pitch_min)
	_roll.pitch_scale = move_toward(_roll.pitch_scale, _roll_pitch_wanted, pitch_step)
	if not _roll.playing:
		_roll.pitch_scale = _roll_pitch_wanted
		_roll.play()


## Keeps the roll on what the ball does: at `speed`, on the ground or not, on which surface.
## Called every physics step.
func follow(speed: float, is_grounded: bool, ground_surface: StringName) -> void:
	_is_on_ground = is_grounded
	if not is_grounded:
		return  # the roll holds as it was for a short hop, then fades (_process)
	var loop: AudioStream = _roll_loop_on(ground_surface)
	if speed < config.roll_min_speed or loop == null:
		_roll_volume_on_ground = 0.0
		return
	if _roll.stream != loop:
		_roll.stream = loop
	var strength: float = _roll_strength_at(speed)
	_roll_volume_on_ground = db_to_linear(
		lerpf(config.roll_volume_min_db, config.roll_volume_max_db, strength)
	)
	_roll_pitch_wanted = lerpf(config.roll_pitch_min, config.roll_pitch_max, strength)


## Plays the knock of the wall hit, louder the harder the hit. Connected to the ball's
## `wall_hit`.
func play_knock(collision: Collision3D) -> void:
	var sounds: BallSurfaceSounds = config.get_sounds_for(collision.surface)
	if sounds == null:
		return
	var strength: float = _impact_strength_at(collision.speed)
	var volume: float = lerpf(config.knock_volume_min_db, config.knock_volume_max_db, strength)
	_play_one_of(sounds.knocks, _knock, volume)


## Plays the thud of the landing, louder the harder the landing. Connected to the ball's
## `landed`.
func play_thud(collision: Collision3D) -> void:
	var sounds: BallSurfaceSounds = config.get_sounds_for(collision.surface)
	if sounds == null:
		return
	var strength: float = _impact_strength_at(collision.speed)
	var volume: float = lerpf(config.thud_volume_min_db, config.thud_volume_max_db, strength)
	_play_one_of(sounds.thuds, _thud, volume)


## Plays the putter's hit on the ball: the swing that fits the shot's speed, louder the harder
## the shot. Connected to the ball's `shot_taken`.
func play_swing(velocity: Vector3) -> void:
	if config.swings.is_empty():
		return
	var strength: float = clampf(velocity.length() / maxf(config.swing_full_speed, 0.001), 0.0, 1.0)
	var hardest: int = config.swings.size() - 1
	_swing.stream = config.swings[mini(int(strength * config.swings.size()), hardest)]
	_swing.volume_db = lerpf(config.swing_volume_min_db, config.swing_volume_max_db, strength)
	_swing.pitch_scale = config.swing_pitch * _vary_pitch()
	_swing.play()


## Seeds the sounds' randomness, so a check hears the same thing every time.
func set_seed(value: int) -> void:
	_random.seed = value


## How loud the roll is now, from 0 to 1.
func get_roll_volume() -> float:
	return _roll_volume


func _add_player(player: AudioStreamPlayer, player_name: StringName) -> void:
	player.name = player_name
	add_child(player)


## The roll's volume a moment later: up it climbs steadily, down it dies away, each step a
## share of what is left, so a quiet roll trails off as slowly as a loud one.
func _fade_towards(wanted: float, delta: float) -> float:
	if wanted >= _roll_volume:
		return move_toward(_roll_volume, wanted, delta / maxf(config.roll_fade_time, 0.001))
	var kept: float = exp(-delta / maxf(config.roll_fade_out_time, 0.001))
	return wanted + (_roll_volume - wanted) * kept


func _roll_loop_on(surface: StringName) -> AudioStream:
	var sounds: BallSurfaceSounds = config.get_sounds_for(surface)
	return null if sounds == null else sounds.roll


## 0 at the slowest rolling speed, 1 at the full speed or faster.
func _roll_strength_at(speed: float) -> float:
	if is_equal_approx(config.roll_min_speed, config.roll_full_speed):
		return 1.0
	var strength: float = inverse_lerp(config.roll_min_speed, config.roll_full_speed, speed)
	return clampf(strength, 0.0, 1.0)


## Plays one of `streams`, picked at random, on `player` at `volume_db`, pitched a little off.
func _play_one_of(streams: Array[AudioStream], player: AudioStreamPlayer, volume_db: float) -> void:
	if streams.is_empty():
		return
	player.stream = streams[_random.randi() % streams.size()]
	player.volume_db = volume_db
	player.pitch_scale = _vary_pitch()
	player.play()


## 0 for the softest impact, 1 for one at the full impact speed or harder.
func _impact_strength_at(speed: float) -> float:
	return clampf(speed / maxf(config.full_impact_speed, 0.001), 0.0, 1.0)


## A pitch a little above or below the sound's own, so repeats don't sound the same.
func _vary_pitch() -> float:
	return 1.0 + _random.randf_range(-1.0, 1.0) * config.pitch_variation
