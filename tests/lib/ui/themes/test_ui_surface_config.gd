extends GdUnitTestSuite
## UiSurfaceConfig: a surface takes its tint and rim from the colour scheme, unless it keeps
## colours of its own. ARC-20.

var _surface: UiSurfaceConfig
var _scheme: UiColourSchemeConfig


func before_test() -> void:
	_scheme = UiColourSchemeConfig.new()
	_scheme.tint = Color.RED
	_scheme.rim = Color.GREEN
	_surface = UiSurfaceConfig.new()
	_surface.own_tint = Color.BLUE
	_surface.own_rim = Color.YELLOW


func test_a_surface_takes_the_tint_and_rim_of_the_scheme() -> void:
	assert_object(_surface.tint_in(_scheme)).is_equal(Color.RED)
	assert_object(_surface.rim_in(_scheme)).is_equal(Color.GREEN)


func test_a_surface_with_its_own_colours_keeps_them_in_every_scheme() -> void:
	_surface.has_own_colours = true

	assert_object(_surface.tint_in(_scheme)).is_equal(Color.BLUE)
	assert_object(_surface.rim_in(_scheme)).is_equal(Color.YELLOW)
