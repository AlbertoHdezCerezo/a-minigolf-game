class_name MaterialContactSoundTones
extends EditableConfig
## The tones of one kind of contact between two materials, and the contact speeds that pick
## among them. The contact speed is how fast the two meet or rub. ARC-09, DBG-01.

## From the softest contact's sound to the hardest's; they share the speeds evenly.
@export var sounds: Array[ContactSound] = []
## Below this contact speed there is no sound.
@export_range(0.0, 10.0, 0.01, "suffix:m/s") var min_contact_speed: float = 0.0
## At this contact speed and faster the contact is at its strongest.
@export_range(0.01, 20.0, 0.01, "suffix:m/s") var full_contact_speed: float = 3.0


## How strong a contact at this speed is: 0 at the slowest that sounds, 1 at the full
## contact speed or faster.
func strength_at(contact_speed: float) -> float:
	if is_equal_approx(min_contact_speed, full_contact_speed):
		return 1.0
	var strength: float = inverse_lerp(min_contact_speed, full_contact_speed, contact_speed)
	return clampf(strength, 0.0, 1.0)


## The tone for a contact at this speed; null when there are none. A contact too slow to
## sound gets the softest tone, so a continuous sound can die away instead of being cut.
func sound_at(contact_speed: float) -> ContactSound:
	if sounds.is_empty():
		return null
	var tone: int = int(strength_at(contact_speed) * sounds.size())
	return sounds[mini(tone, sounds.size() - 1)]


## Whether a contact at this speed makes a sound at all.
func is_heard_at(contact_speed: float) -> bool:
	return not sounds.is_empty() and contact_speed >= min_contact_speed
