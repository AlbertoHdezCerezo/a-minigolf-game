class_name BallSurfaceSounds
extends Resource
## What the ball sounds like on one kind of surface. BallAudioConfig holds one for every
## surface that has none of its own, and one per surface that does. BALL-06.

## The loop played while the ball rolls on the surface.
@export var roll: AudioStream
## Played when the ball hits the surface as a wall; one is picked at random.
@export var knocks: Array[AudioStream] = []
## Played when the ball lands on the surface after a jump; one is picked at random.
@export var thuds: Array[AudioStream] = []
