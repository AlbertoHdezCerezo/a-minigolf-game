class_name ContactSound
extends EditableConfig
## One recording of a contact and how it is played. It knows nothing of materials or speeds:
## it is told how strong the contact is, from 0 to 1. ARC-09, DBG-01.

## The recording.
@export var track: AudioStream
## A loop held while the contact lasts (a roll), or a sound played once (a knock).
@export var is_continuous: bool = false

@export_group("Volume")
## Volume at the weakest contact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var volume_min_db: float = -24.0
## Volume at the strongest contact.
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var volume_max_db: float = 0.0

@export_group("Pitch")
## Pitch at the weakest contact: above 1 it sounds higher.
@export_range(0.1, 4.0, 0.01) var pitch_min: float = 1.0
## Pitch at the strongest contact.
@export_range(0.1, 4.0, 0.01) var pitch_max: float = 1.0
## Random pitch change of each burst, up or down, so repeats don't sound the same.
@export_range(0.0, 1.0, 0.01) var pitch_variation: float = 0.0

@export_group("Pace")
## How long a continuous sound takes to come in, so it never starts with a click.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_in_time: float = 0.08
## How slowly a continuous sound dies away: after this long it is at about a third of what
## it was, and it keeps falling at that rate.
@export_range(0.01, 2.0, 0.01, "suffix:s") var fade_out_time: float = 0.25
## How long a continuous sound plays on after contact is lost, so a short gap in the
## contact is not a gap in the sound.
@export_range(0.0, 1.0, 0.01, "suffix:s") var contact_lost_time: float = 0.12


## The volume for a contact of this strength, in decibels.
func volume_db_at(strength: float) -> float:
	return lerpf(volume_min_db, volume_max_db, strength)


## The pitch for a contact of this strength.
func pitch_at(strength: float) -> float:
	return lerpf(pitch_min, pitch_max, strength)
