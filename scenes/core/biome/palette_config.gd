class_name PaletteConfig
extends EditableConfig
## The base colours of a biome's hole: floor, walls, tee, cup, flag and trail. The ambient
## light gives each face its tone and the sun its shadows. ART-01.

## Every surface the ball rolls on, and the blocks under it.
@export var floor_color: Color = Color("#B9C76A")
## The walls the ball bounces off.
@export var wall_color: Color = Color("#DDD3AC")
## The chalk ring of the tee. A placeholder until it is picked in the Biome Lab (DBG-02).
@export var tee_color: Color = Color("#E8E4CC")
## The cup's opening.
@export var cup_color: Color = Color("#4E5A45")
## The flag: the one saturated colour, so the target stands out.
@export var flag_color: Color = Color("#F2542D")
## The ball's trail on the floor. A placeholder until it is picked in the Biome Lab (DBG-02).
@export var trail_color: Color = Color("#A3B15D")
