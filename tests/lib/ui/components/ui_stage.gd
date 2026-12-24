extends RefCounted
## A small UI for a test to press: a root with its theme, the router its presses come
## through, and a pretend touch screen. What a test adds to it is wired as whoever builds a
## screen wires it. Test helper.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

## More frames than anything in the library takes to move.
const MAX_FRAMES: int = 600

var root: UiRoot
var router: DragInputRouter
var screen: FakeTouchScreen
var input: InputConfig = InputConfig.new()
## The colours of the theme over the dark background the root starts with.
var scheme: UiColourSchemeConfig

var _suite: GdUnitTestSuite


## Puts the stage in [param suite], which frees it. Nothing takes time unless
## [param is_moving].
func _init(suite: GdUnitTestSuite, is_moving: bool = false) -> void:
	_suite = suite
	# A fingertip no wider than the controls, so a press beside one misses it.
	input.min_touch_size = 0.0
	root = suite.auto_free(UiRootFixture.make(is_moving))
	scheme = root.ui_theme.on_dark
	suite.add_child(root)
	# As large as the screen, so what fills it or opens in its middle has room.
	root.size = suite.get_viewport().get_visible_rect().size
	router = suite.auto_free(DragInputRouter.new())
	router.config = input
	suite.add_child(router)
	screen = FakeTouchScreen.new(suite.get_viewport())


## Adds [param control] to the root at [param at], wired to the router. With
## [param is_glass] it is drawn by a material, whose colours a test can read.
func add(control: Control, at: Vector2 = Vector2.ZERO, is_glass: bool = false) -> void:
	if is_glass:
		control.material = UiRootFixture.glass()
	control.position = at
	root.add_child(control)
	wire(control)


## Wires what is under [param node] to the router again, for what was made after it was
## added.
func wire(node: Node) -> void:
	DraggableControl.configure_all_in(node, input)
	Draggable.connect_all_in(node, router)


## Taps the middle of [param control].
func tap(control: Control) -> void:
	screen.tap(0, centre_of(control))


## Returns the middle of [param control] on the screen.
func centre_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


## Moves the pointer to [param at].
func point_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_suite.get_viewport().push_input(motion, true)


## Presses the key of [param action].
func press_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_suite.get_viewport().push_input(event, true)


## Returns the colour the material of [param panel] fills it with.
func background_of(panel: UiPanel) -> Color:
	return (panel.material as ShaderMaterial).get_shader_parameter(&"tint")


## Returns the colour the material of [param panel] draws its border in.
func border_of(panel: UiPanel) -> Color:
	return (panel.material as ShaderMaterial).get_shader_parameter(&"rim_color")
