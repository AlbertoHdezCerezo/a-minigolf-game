class_name SoundContact
extends RefCounted
## Two sources of contact sounds in contact: the one moving and the one it moves against.
## Tells how fast they move against each other and what that sounds like. ARC-09.

## The side that moves.
var moving: ContactSoundSource
## The other side; null for a body with no source, taken to stand still.
var still: ContactSoundSource


func _init(moving_source: ContactSoundSource, still_source: ContactSoundSource) -> void:
	moving = moving_source
	still = still_source


## How fast the two move against each other.
func get_speed() -> float:
	var still_velocity: Vector3 = Vector3.ZERO if still == null else still.get_velocity()
	return (moving.get_velocity() - still_velocity).length()


## What the moving side sounds like against the other: the pair's own sounds, or the moving
## material's default ones when the other side has no source or no material. Null when the
## moving side has no material.
func get_sounds() -> MaterialContactSounds:
	if moving.material == null:
		return null
	return moving.material.sounds_against(null if still == null else still.material)
