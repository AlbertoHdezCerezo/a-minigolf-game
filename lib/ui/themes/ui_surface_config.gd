class_name UiSurfaceConfig
extends EditableConfig
## What one kind of surface looks like: a panel, a card. Its shape and padding name steps
## of the scales. Its background and border are the colour scheme's, unless it keeps
## colours of its own to look the same over every background. ARC-20.

@export_group("Shape")
## How round its corners are.
@export var radius: UiScalesConfig.Radius = UiScalesConfig.Radius.FULL
## The space left and right of its content.
@export var padding_x: UiScalesConfig.Space = UiScalesConfig.Space.MD
## The space above and below its content.
@export var padding_y: UiScalesConfig.Space = UiScalesConfig.Space.SM

## Width of the line around it. Half pixels are drawn smoothed.
@export_range(0.0, 4.0, 0.5, "suffix:px") var border_width: float = 1.0

@export_group("Own colours")
## Whether it keeps the two colours below instead of the scheme's.
@export var has_own_colours: bool = false
## Its own background; the alpha says how much.
@export var own_background: Color = Color(0.0, 0.0, 0.0, 0.55)
## Its own hairline.
@export var own_border: Color = Color.WHITE


## Returns its background when drawn in [param scheme].
func background_in(scheme: UiColourSchemeConfig) -> Color:
	return own_background if has_own_colours else scheme.background


## Returns the colour of its hairline when drawn in [param scheme].
func border_in(scheme: UiColourSchemeConfig) -> Color:
	return own_border if has_own_colours else scheme.border
