class_name BallAudioConfig
extends EditableConfig
## Volumes and pitch of the ball's sounds, read by BallAudio. BALL-06.

@export_group("Roll")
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

@export_group("Impacts")
## Volume of a knock on a wall at the softest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var knock_volume_min_db: float = -24.0
## Volume of a knock on a wall at the hardest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var knock_volume_max_db: float = 0.0
## Volume of a thud on landing at the softest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var thud_volume_min_db: float = -24.0
## Volume of a thud on landing at the hardest impact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var thud_volume_max_db: float = 0.0
## Random pitch change of each knock and thud, up or down, so repeats don't sound the same.
@export_range(0.0, 1.0, 0.01) var pitch_variation: float = 0.1
