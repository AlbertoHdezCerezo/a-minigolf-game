class_name PaperLookConfig
extends EditableConfig
## How everything made of paper looks: its light, its shadows, its grain and ink, and how
## stickers peel, and stick down when pressed. Lengths are design pixels. The library keeps its own,
## `paper_look.tres`. FRONT-06, ART-01, CODE-04.

@export_group("Light")
## The tint of a side turned to the light. It can pass 1: a lit edge is brighter than the paper.
@export var lit_tint: Color = Color(1.07, 1.04, 1.03)
## The tint of a side turned away from the light.
@export var shade_tint: Color = Color(0.68, 0.61, 0.75)
## The tint of what lies in a soft shadow, as the hollow of a peeling corner.
@export var hollow_tint: Color = Color(0.74, 0.68, 0.8)

@export_group("Shadows")
@export var shadow_color: Color = Color(0.23, 0.17, 0.36)
## How dark a shadow is.
@export_range(0.0, 1.0, 0.01) var shadow_strength: float = 0.4
## How soft the edge of a shadow is: just enough to smooth it.
@export_range(0.1, 10.0, 0.1) var shadow_blur: float = 0.5

@export_group("Paper")
## The grain, a picture that repeats.
@export var grain_texture: Texture2D
## How strong the grain is on paper that has all of it.
@export_range(0.0, 1.0, 0.01) var grain: float = 0.45
## How worn printed ink is.
@export_range(0.0, 1.0, 0.01) var ink_wear: float = 0.25

@export_group("Stickers")
@export_range(0.1, 10.0, 0.1) var sticker_thickness: float = 1.7
## The flat cut round the front edge of a sticker.
@export_range(0.0, 2.0, 0.1) var sticker_cut: float = 0.5
@export var sticker_side_color: Color = Color("f1ece2")
## How far from its corner a sticker peels, across and down.
@export var sticker_reach: Vector2 = Vector2(74.0, 46.0)
## How high the corner of a sticker stands.
@export_range(0.0, 40.0, 0.5) var sticker_curl: float = 13.0
## The same two for a round sticker.
@export var round_reach: Vector2 = Vector2(36.0, 36.0)
@export_range(0.0, 40.0, 0.5) var round_curl: float = 11.0
## How dark the hollow under a peeling corner gets.
@export_range(0.0, 1.0, 0.01) var crease: float = 0.14
## How clearly the bend of a sticker shows in the light.
@export_range(0.0, 2.0, 0.01) var bend_shading: float = 0.32
## How bright the reflections on a sticker are.
@export_range(0.0, 1.0, 0.01) var sheen: float = 0.13

@export_group("Presses")
## How much of its peel a sticker keeps under a mouse, as if about to be stuck down. Pressed, it
## keeps none.
@export_range(0.0, 1.0, 0.01) var hovered_peel: float = 0.5
## How fast its corner goes down and comes back up, and how little it swings as it gets there.
@export_range(1.0, 60.0, 0.5) var peel_rate: float = 24.0
@export_range(0.1, 1.0, 0.01) var peel_damping: float = 0.7
## The size of a sticker pressed down, as a share of its own.
@export_range(0.5, 1.0, 0.01) var pressed_scale: float = 0.95
## How much of its thickness and of its shadow it loses.
@export_range(0.0, 1.0, 0.01) var pressed_flattening: float = 0.55
@export_range(0.0, 1.0, 0.01) var pressed_shadow_loss: float = 0.45
## How fast a sticker sinks and comes back.
@export_range(1.0, 60.0, 0.5) var press_rate: float = 22.0
## How far outside a sticker a finger still presses it, and one narrower than
## [member small_width].
@export_range(0.0, 40.0, 1.0) var press_margin: float = 3.0
@export_range(0.0, 40.0, 1.0) var small_press_margin: float = 10.0
@export_range(0.0, 200.0, 1.0) var small_width: float = 60.0
