class_name LevelIntroductionConfig
extends EditableConfig
## How long each part of the introduction of a level takes, and how its ball falls. How the title
## opens and closes are animations of LevelTitle. RULE-07, FLOW-07, CODE-04.

@export_group("Title")
## How long the title waits as a hole arrives.
@export_range(0.0, 3.0, 0.01, "suffix:s") var title_wait: float = 0.16
## How long it stays once it is open.
@export_range(0.0, 5.0, 0.01, "suffix:s") var title_stay: float = 0.5
## How long it stays with reduced motion, where opening it leaves less time to read.
@export_range(0.0, 5.0, 0.01, "suffix:s") var reduced_title_stay: float = 1.2
## How long the title waits as the menu gives way.
@export_range(0.0, 3.0, 0.01, "suffix:s") var menu_title_wait: float = 0.1
## How long it stays there, when no shot closes it before.
@export_range(0.0, 5.0, 0.01, "suffix:s") var menu_title_stay: float = 1.45

@export_group("HUD")
## How long the HUD waits once the title begins to close, and how long it takes to come.
@export var hud_in: Vector2 = Vector2(0.25, 0.46)

@export_group("Ball")
## How long the ball takes to grow out of the dot the line shrinks to, as the title ends.
@export_range(0.0, 1.0, 0.01, "suffix:s") var emerge_time: float = 0.07
## How long it falls.
@export_range(0.05, 3.0, 0.01, "suffix:s") var fall_time: float = 0.62
## How far it hops before it falls: more makes a higher arc.
@export_range(0.0, 300.0, 1.0, "suffix:px") var hop: float = 70.0
## Its two bounces on the tee: how high, in metres, and how long.
@export var first_bounce: Vector2 = Vector2(0.075, 0.21)
@export var second_bounce: Vector2 = Vector2(0.018, 0.13)
## How long ago the end of its trail was where it is.
@export_range(0.0, 1.0, 0.005, "suffix:s") var trail_time: float = 0.115
