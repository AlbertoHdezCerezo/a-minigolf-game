class_name MusicLayer
extends SoundscapeLayer
## A very quiet music with no loop: slow chords that come and go, and over each a few notes of
## it, one by one, a little different each time. SND-01, ARC-36.

## The key of the chords in a file.
const CHORDS: String = "chords"
const MAX_CHORDS: int = 16
const MAX_TONES: int = 8
## How far from the root a tone can be, in semitones.
const FURTHEST_TONE: int = 48

## The name of the instrument: its folder in [member folder].
@export var instrument: StringName
## The note the chords are counted from, as MIDI numbers them: 60 is the middle C.
@export_range(24, 96, 1) var root: int = 53
## How long a chord has until the next one.
@export_range(2.0, 60.0, 0.5) var seconds_per_chord: float = 15.0
## How long between two notes of a chord.
@export_range(0.05, 10.0, 0.05) var seconds_per_note: float = 0.7
## How long after its chord the first note comes, at the earliest.
@export_range(0.0, 30.0, 0.1) var first_note_after: float = 3.0
## How much later than that it can come.
@export_range(0.0, 30.0, 0.1) var first_note_spread: float = 2.0
## How loud the chords are next to the notes, from 0 to 1. At 0 there are only notes.
@export_range(0.0, 1.0, 0.01) var chord_volume: float = 1.0

## The chords, played in this order, round and round: each is its tones from the lowest up, in
## semitones from [member root].
var chords: Array[PackedInt32Array] = []
## The folder the instruments are in.
var folder: String


func new_player() -> SoundscapeLayerPlayer:
	return MusicLayerPlayer.new(self)


func get_problem() -> String:
	if chords.is_empty():
		return "chords has at least one chord."
	if not Instrument.is_in(folder.path_join(instrument)):
		return 'there is no instrument "%s".' % instrument
	return ""


## Loads the sounds of the instrument.
func load_instrument() -> Instrument:
	return Instrument.new(folder.path_join(instrument))


func get_values() -> Dictionary:
	var values: Dictionary = super()
	values[CHORDS] = chords.map(func(chord: PackedInt32Array) -> Array: return Array(chord))
	return values


func read_values(values: Dictionary, skipped: PackedStringArray) -> String:
	if values.has(CHORDS):
		var reason: String = _read_chords(values[CHORDS])
		if not reason.is_empty():
			return reason
	return super(values, skipped + PackedStringArray([CHORDS]))


func _read_chords(value: Variant) -> String:
	if value is not Array:
		return "chords is a list of chords."
	var list: Array = value
	if list.size() > MAX_CHORDS:
		return "chords has at most %d chords." % MAX_CHORDS
	var read: Array[PackedInt32Array] = []
	for entry: Variant in list:
		var chord: PackedInt32Array = _chord_of(entry)
		if chord.is_empty():
			return (
				"a chord is 1 to %d whole numbers from %d to %d."
				% [MAX_TONES, -FURTHEST_TONE, FURTHEST_TONE]
			)
		read.append(chord)
	chords = read
	return ""


## The chord [param entry] is, or an empty one when it is not a chord.
func _chord_of(entry: Variant) -> PackedInt32Array:
	var chord: PackedInt32Array = []
	if entry is not Array:
		return chord
	var tones: Array = entry
	if tones.size() > MAX_TONES:
		return chord
	for tone: Variant in tones:
		if tone is not float and tone is not int:
			return PackedInt32Array()
		var number: float = tone
		if absf(number) > FURTHEST_TONE or number != roundf(number):
			return PackedInt32Array()
		chord.append(roundi(number))
	return chord
