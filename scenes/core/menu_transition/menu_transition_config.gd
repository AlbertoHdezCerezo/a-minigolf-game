class_name MenuTransitionConfig
extends EditableConfig
## How the level lies behind the menu, and how it settles as the menu gives way to it. Moves are a
## wait and a time in seconds. FLOW-08, ARC-34, CODE-04.

@export_group("Behind the menu")
## How far up the screen the level lies, which leaves room for the hints.
@export_range(0.0, 200.0, 1.0, "suffix:px") var raised: float = 78.0
## How large it looks there, as a share of its size in the game: it lies further away, which leaves
## room for the notebooks.
@export_range(0.5, 1.0, 0.01) var size: float = 0.86
## The heights between which the level fades into the fog there: its top and its bottom, in metres.
@export var fog_heights: Vector2 = Vector2(0.0, -0.5)

@export_group("Into the level")
## The level slides into its place.
@export var slide_in: Vector2 = Vector2(0.1, 1.3)
## It comes nearer. Sooner than it slides: a pull counts for more on a level that shows smaller.
@export var grow_in: Vector2 = Vector2(0.0, 0.45)
## The fog goes back to the biome's.
@export var fog_in: Vector2 = Vector2(0.0, 0.55)
## The HUD comes once the notebooks are gone.
@export var hud_in: Vector2 = Vector2(0.75, 0.7)

@export_group("Back to the menu")
@export var slide_out: Vector2 = Vector2(0.1, 1.3)
@export var shrink_out: Vector2 = Vector2(0.1, 1.3)
@export var fog_out: Vector2 = Vector2(0.3, 0.8)
@export var hud_out: Vector2 = Vector2(0.0, 0.4)

@export_group("Another biome")
## How long the hole takes to change its biome behind the menu.
@export_range(0.01, 2.0, 0.01) var biome_time: float = 0.35

@export_group("Reduced motion")
## How long the HUD fades.
@export_range(0.01, 1.0, 0.01) var fade_time: float = 0.15
