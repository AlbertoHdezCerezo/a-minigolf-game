class_name PaletteConfig
extends EditableConfig
## The colours of a biome's hole. The ground, the floor and the border walls each have three
## colours of their own: one for faces that point up, one for sides that face the light and
## one for sides that face away. The side colours have a hue of their own; they are not darker
## copies of the top. The painted light picks between them by the way a face points (see
## painted_light.gdshaderinc). The tee, the cup, the flag and the trail have one colour each;
## the water has four.
## ART-01.

@export_group("Ground")
## The blocks under the tiles, where they point up.
@export var ground_top_color: Color = Color("#B9C76A")
## The blocks' sides that face the light.
@export var ground_lit_color: Color = Color("#8E9A66")
## The blocks' sides that face away from the light.
@export var ground_shade_color: Color = Color("#6F7D61")

@export_group("Floor")
## The surface the ball rolls on.
@export var floor_top_color: Color = Color("#B9C76A")
## A slope of the floor that faces the light blends towards this colour.
@export var floor_lit_color: Color = Color("#8E9A66")
## A slope of the floor that faces away from the light blends towards this colour.
@export var floor_shade_color: Color = Color("#6F7D61")

@export_group("Walls")
## The top of the walls the ball bounces off.
@export var wall_top_color: Color = Color("#F7F0DA")
## The walls' sides that face the light: close to the top, so a wall reads as one piece.
@export var wall_lit_color: Color = Color("#E8DEC4")
## The walls' sides that face away from the light.
@export var wall_shade_color: Color = Color("#D2C7B4")

@export_group("Marks")
## The chalk ring of the tee.
@export var tee_color: Color = Color("#F7F0DA")
## The cup's opening.
@export var cup_color: Color = Color("#4E5A45")
## The flag: the one saturated colour, so the target stands out.
@export var flag_color: Color = Color("#F2542D")
## The ball's trail on the floor. A placeholder until it is picked in the Biome Lab (DBG-02).
@export var trail_color: Color = Color("#A3B15D")

@export_group("Water")
## The surface of the water.
@export var water_color: Color = Color("#5E9FA6")
## What the water turns to far from its shore.
@export var water_deep_color: Color = Color("#3B6E8C")
## The band where the water meets its shore, and the rings of a splash.
@export var water_foam_color: Color = Color("#EAF2DC")
## The dark shapes on the water, all in one flat colour: the shadows of the sun, the hole and
## the ball reflected, and what sank. Darker than the water, or the sun's shadows do not show.
@export var water_reflection_color: Color = Color("#34617B")
