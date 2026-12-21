class_name SoundMaterial
extends Resource
## What something is made of, for its sounds: a ball, felt, a wooden wall. A material holds
## what it sounds like against the others when it is the one moving. ARC-09.

## Its sounds against the materials that have their own, by SoundMaterial. The keys are typed
## as Resource: a dictionary typed with its own class keeps the script alive at exit, and Godot
## reports a leak.
@export var contacts: Dictionary[Resource, MaterialContactSounds] = {}
## Its sounds against every other material, and against a body that names none.
@export var default_contacts: MaterialContactSounds


## What this material sounds like when it moves against `other`: the pair's own sounds, or
## the default ones.
func sounds_against(other: SoundMaterial) -> MaterialContactSounds:
	return contacts.get(other, default_contacts)
