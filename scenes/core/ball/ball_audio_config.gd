class_name BallAudioConfig
extends EditableConfig
## The ball's sounds, their volumes and their pitch, read by BallAudio. The sounds depend on
## the surface the ball touches; a surface is named by its body (Collision3D.surface). BALL-06.

@export_group("Surfaces")
## The sounds on every surface that has none of its own.
@export var default_sounds: BallSurfaceSounds
## The sounds on the surfaces that have their own, by the surface's name.
@export var sounds_by_surface: Dictionary[StringName, BallSurfaceSounds] = {}

@export_group("Roll")
## The ball rolls silently below this speed.
@export_range(0.0, 1.0, 0.01, "suffix:m/s") var roll_min_speed: float = 0.05
## Volume of the roll at the slowest rolling speed.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var roll_volume_min_db: float = -30.0
## Volume of the roll at roll_full_speed and faster.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var roll_volume_max_db: float = -8.0
## Pitch of the roll at the slowest rolling speed.
@export_range(0.1, 4.0, 0.01) var roll_pitch_min: float = 0.8
## Pitch of the roll at roll_full_speed and faster.
@export_range(0.1, 4.0, 0.01) var roll_pitch_max: float = 1.2
## Rolling speed at which the roll reaches its loudest and highest.
@export_range(0.01, 10.0, 0.01, "suffix:m/s") var roll_full_speed: float = 3.0
## How long the roll takes to fade in, so it never starts with a click.
@export_range(0.01, 1.0, 0.01, "suffix:s") var roll_fade_time: float = 0.08
## How slowly the roll dies away when the ball slows or stops: after this long it is at about
## a third of what it was, and it keeps falling at that rate.
@export_range(0.01, 2.0, 0.01, "suffix:s") var roll_fade_out_time: float = 0.25
## How long the roll keeps playing after the ball leaves the ground, so the small hop off a
## wall or a bump doesn't cut it.
@export_range(0.0, 1.0, 0.01, "suffix:s") var roll_air_hold_time: float = 0.12

@export_group("Swing")
## The putter's hits on the ball, from the softest shot's to the hardest's.
@export var swings: Array[AudioStream] = []
## Shot speed at which the swing is the hardest one, at its loudest.
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var swing_full_speed: float = 4.0
## Pitch of the swing, before its random change: above 1 it sounds higher.
@export_range(0.1, 4.0, 0.01) var swing_pitch: float = 1.15
## Volume of the swing at the softest shot.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var swing_volume_min_db: float = -10.0
## Volume of the swing at the hardest shot.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var swing_volume_max_db: float = 0.0

@export_group("Impacts")
## Impact speed at which a knock or a thud is at its loudest.
@export_range(0.1, 10.0, 0.1, "suffix:m/s") var full_impact_speed: float = 3.0
## Volume of a knock on a wall at the softest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var knock_volume_min_db: float = -24.0
## Volume of a knock on a wall at the hardest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var knock_volume_max_db: float = 0.0
## Volume of a thud on landing at the softest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var thud_volume_min_db: float = -24.0
## Volume of a thud on landing at the hardest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var thud_volume_max_db: float = 0.0
## Random pitch change of each swing, knock and thud, up or down, so repeats don't sound the same.
@export_range(0.0, 1.0, 0.01) var pitch_variation: float = 0.1


## The sounds on the surface with this name: its own, or the default ones.
func get_sounds_for(surface: StringName) -> BallSurfaceSounds:
	return sounds_by_surface.get(surface, default_sounds)
