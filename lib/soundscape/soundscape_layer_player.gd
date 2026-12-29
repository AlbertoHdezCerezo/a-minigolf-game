@abstract class_name SoundscapeLayerPlayer
extends Node
## Plays one layer of a soundscape for as long as it is in the tree, at the loudness its
## [SoundscapePlayer] gives it. ARC-36.

## How loud the soundscape is now, from 0 to 1: the player of the layer multiplies it by the
## layer's own volume, every frame, so a fade and a live edit are both heard.
var loudness: float = 0.0
