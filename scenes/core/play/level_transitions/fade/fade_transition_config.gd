class_name FadeTransitionConfig
extends EditableConfig
## How long each part of a FadeTransition takes. FLOW-07, ARC-34, CODE-04.

## How long one hole takes to fade into the next. The HUD comes back with it.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_time: float = 0.3
## How long the HUD takes to leave before that.
@export_range(0.01, 1.0, 0.01, "suffix:s") var hud_out_time: float = 0.12
