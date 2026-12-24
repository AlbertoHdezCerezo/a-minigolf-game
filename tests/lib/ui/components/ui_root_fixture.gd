extends RefCounted
## Makes the root of a small UI, with a theme whose values a test can tell apart, and the
## glass a panel can be drawn with. Test helper.

const JOST: Font = preload("res://assets/fonts/jost/jost.ttf")
const GLASS: Shader = preload("res://utils/shaders/glass.gdshader")
## Long enough for a test to catch a turn on its way.
const MOVING_TIME: float = 0.6


## Returns a root over a dark background, where nothing takes time unless [param is_moving].
## Its panel is a pill in the colours of the scheme; its card has corners and its own
## colours.
static func make(is_moving: bool = false) -> UiRoot:
	var theme := UiThemeConfig.new()
	theme.scales = UiScalesConfig.new()
	theme.scales.font = JOST
	theme.scales.duration_normal = MOVING_TIME
	theme.title = UiTextRoleConfig.new()
	theme.body = UiTextRoleConfig.new()
	theme.numeric = UiTextRoleConfig.new()
	theme.caption = UiTextRoleConfig.new()
	theme.on_dark = UiColourSchemeConfig.new()
	theme.on_light = UiColourSchemeConfig.new()
	theme.on_light.ink = Color.BLACK
	theme.on_light.ink_quiet = Color(0.0, 0.0, 0.0, 0.75)
	theme.on_light.border = Color(0.0, 0.0, 0.0, 0.35)
	theme.panel = UiSurfaceConfig.new()
	theme.card = UiSurfaceConfig.new()
	theme.control = UiSurfaceConfig.new()
	theme.popup = UiSurfaceConfig.new()
	theme.popup.radius = UiScalesConfig.Radius.SM
	theme.card.radius = UiScalesConfig.Radius.MD
	theme.card.has_own_colours = true
	var root := UiRoot.new()
	root.ui_theme = theme
	root.settings = UiSettings.new()
	root.settings.reduces_motion = not is_moving
	return root


## Returns a material that draws a panel as a glass.
static func glass() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GLASS
	return material
