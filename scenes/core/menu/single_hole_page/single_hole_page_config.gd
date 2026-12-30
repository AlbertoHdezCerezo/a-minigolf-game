class_name SingleHolePageConfig
extends EditableConfig
## How the strip of photos and the note of Single Hole lie and move. Lengths are design pixels,
## times are seconds, angles are degrees, and moves are a wait and a time. FRONT-04, CODE-04.

@export_group("Strip")
## Where the photo in the middle lies: right of the middle of the screen, and down it.
@export var place: Vector2 = Vector2(125.0, 500.0)
@export_range(-45.0, 45.0, 0.1) var turn: float = -7.0
## How high over the page the strip lies: over the wire.
@export_range(0.0, 60.0, 0.5) var lift: float = 16.0
## From the middle of a photo to the middle of the next.
@export_range(10.0, 400.0, 1.0) var pitch: float = 148.0
## A photo that is still developing: the colour over it, and how much of it.
@export var veil: Color = Color(0.215, 0.19, 0.185, 0.9)

@export_group("Finger")
## A finger that moves less than this taps.
@export_range(0.0, 40.0, 0.5) var tap_reach: float = 5.0
## How fast the strip settles on a photo.
@export_range(0.1, 30.0, 0.1) var settle_rate: float = 5.0
## How far a flick carries it, as the seconds it goes on at its speed, and at most how many photos.
@export_range(0.0, 2.0, 0.01) var throw_time: float = 0.3
@export_range(0.0, 20.0, 0.5) var throw_most: float = 4.0
## How much of the finger's way it follows past its ends.
@export_range(0.0, 1.0, 0.01) var held_back: float = 0.35

@export_group("Note")
## Where the left edge of the note stops, right of the middle of the screen, and its turn there.
@export_range(-300.0, 0.0, 1.0) var note_left: float = -187.0
@export_range(-45.0, 45.0, 0.1) var note_turn: float = 3.0
## The note comes out when the strip goes slower than this, in photos per second, with a photo
## this near the middle. It goes back in when the strip goes faster than [member hurried].
@export_range(0.01, 5.0, 0.01) var calm: float = 0.45
@export_range(0.01, 5.0, 0.01) var hurried: float = 0.72
@export_range(0.01, 0.5, 0.01) var near: float = 0.25
## It is all in when its photo is this far from the middle, and all out from the second on.
@export var pulled_in: Vector2 = Vector2(0.8, 0.35)
@export_range(0.05, 3.0, 0.05) var note_out_time: float = 0.55
@export_range(0.05, 3.0, 0.05) var note_in_time: float = 0.3

@export_group("Coming and going")
## The strip comes up from under the screen: how much further it is turned there, and how it comes.
@export_range(-45.0, 45.0, 0.5) var swing: float = 9.0
## It comes after the notebooks around it have set off, and takes longer, so it moves on its own.
@export var come: Vector2 = Vector2(2.3, 1.7)
## How much it slides ahead at first and glides at the end: 1 moves it as evenly as a notebook.
@export_range(1.0, 4.0, 0.1) var glide: float = 1.6
## How it leaves, and how it leaves for a level.
@export var leave: Vector2 = Vector2(0.0, 0.5)
@export var leave_to_play: Vector2 = Vector2(0.0, 0.8)

@export_group("Lean")
## The strip and the note only lie on the page: each leans by its own share of the notebook's lean,
## twists by a share of the sideways one, and does it in its own time.
@export var strip_lean: Vector2 = Vector2(1.7, -0.3)
@export_range(0.1, 30.0, 0.1) var strip_rate: float = 3.6
@export_range(0.05, 1.0, 0.01) var strip_damping: float = 0.6
@export var note_lean: Vector2 = Vector2(0.4, 0.45)
@export_range(0.1, 30.0, 0.1) var note_rate: float = 6.5
@export_range(0.05, 1.0, 0.01) var note_damping: float = 0.5

@export_group("Sound")
## Photos that pass sooner than this after the last one heard are not heard: a flick is no rattle,
## and none cuts the one before.
@export_range(0.0, 1.0, 0.01) var photo_gap: float = 0.2
