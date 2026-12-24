class_name UiSurfaceConfig
extends EditableConfig
## What one kind of glass surface looks like: a panel, a card. Its shape and padding name
## steps of the scales. Its tint and rim are the colour scheme's, unless it keeps colours of
## its own to look the same over every background. ARC-20.

@export_group("Shape")
## How round its corners are.
@export var radius: UiScalesConfig.Radius = UiScalesConfig.Radius.FULL
## The space left and right of its content.
@export var padding_x: UiScalesConfig.Space = UiScalesConfig.Space.MD
## The space above and below its content.
@export var padding_y: UiScalesConfig.Space = UiScalesConfig.Space.SM

@export_group("Glass")
## How much it blurs what is behind it: 0 is clear glass. Each step doubles the blur.
@export_range(0.0, 6.0, 0.1) var blur: float = 3.0
## How vivid the colours behind it stay: 1 leaves them as they are.
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0
## Width of the hairline around it.
@export_range(0.0, 4.0, 0.1, "suffix:px") var rim_width: float = 1.0

@export_group("Own colours")
## Whether it keeps the two colours below instead of the scheme's.
@export var has_own_colours: bool = false
## Its own tint; the alpha says how much.
@export var own_tint: Color = Color(0.0, 0.0, 0.0, 0.55)
## Its own hairline.
@export var own_rim: Color = Color.WHITE


## Returns the tint over its glass when drawn in [param scheme].
func tint_in(scheme: UiColourSchemeConfig) -> Color:
	return own_tint if has_own_colours else scheme.tint


## Returns the colour of its hairline when drawn in [param scheme].
func rim_in(scheme: UiColourSchemeConfig) -> Color:
	return own_rim if has_own_colours else scheme.rim
