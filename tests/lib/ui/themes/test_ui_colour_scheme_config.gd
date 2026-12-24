extends GdUnitTestSuite
## UiColourSchemeConfig: each role gives its own colour. ARC-20, ART-01.

var _scheme: UiColourSchemeConfig


func before_test() -> void:
	_scheme = UiColourSchemeConfig.new()
	_scheme.ink = Color.RED
	_scheme.ink_quiet = Color.GREEN
	_scheme.ink_faint = Color.BLUE
	_scheme.accent = Color.YELLOW


func test_each_role_gives_its_colour() -> void:
	var colours: Array[Color] = []
	for role: UiColourSchemeConfig.Ink in UiColourSchemeConfig.Ink.values():
		colours.append(_scheme.ink_of(role))

	assert_array(colours).is_equal([Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW])
