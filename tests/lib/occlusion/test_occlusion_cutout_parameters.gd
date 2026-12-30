extends GdUnitTestSuite
## OcclusionCutoutParameters: its names are declared in the project, it starts closed, and
## clearing it closes the circle. ARC-07, ARC-16.

const SETTING_PREFIX: String = "shader_globals/"


func test_every_name_is_declared_in_the_project() -> void:
	for parameter: StringName in OcclusionCutoutParameters.NAMES:
		(
			assert_bool(ProjectSettings.has_setting(SETTING_PREFIX + parameter))
			. override_failure_message("%s is not declared in the project settings" % parameter)
			. is_true()
		)


func test_it_starts_closed() -> void:
	var parameters := OcclusionCutoutParameters.new()

	assert_float(parameters.radius).is_equal(0.0)


func test_clearing_closes_the_circle_and_keeps_its_place() -> void:
	var parameters := OcclusionCutoutParameters.new()
	parameters.position = Vector3(1.0, 2.0, 3.0)
	parameters.radius = 0.3
	parameters.write()

	parameters.clear()

	assert_float(parameters.radius).is_equal(0.0)
	assert_that(parameters.position).is_equal(Vector3(1.0, 2.0, 3.0))
