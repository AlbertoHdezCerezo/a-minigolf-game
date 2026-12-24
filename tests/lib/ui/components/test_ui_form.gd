extends GdUnitTestSuite
## UiForm: a list of named settings under a heading. It makes the labels of its rows all
## as wide. ARC-21.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const FORM: PackedScene = preload("res://lib/ui/components/ui_form.tscn")
const ROW: PackedScene = preload("res://lib/ui/components/ui_form_row.tscn")

var _stage: UiStage
var _form: UiForm


func before_test() -> void:
	_stage = UiStage.new(self)
	_form = FORM.instantiate()
	_form.label_width = 80.0
	_form.add_child(ROW.instantiate())
	_stage.add(_form)


func test_with_no_heading_it_shows_none() -> void:
	assert_bool(_heading().visible).is_false()


func test_it_shows_its_heading() -> void:
	_form.heading = "Sky"

	assert_bool(_heading().visible).is_true()
	assert_str(_heading().text).is_equal("Sky")


func test_its_rows_have_its_label_width() -> void:
	assert_float(_form.get_rows()[0].label_width).is_equal(80.0)


func test_a_new_label_width_reaches_every_row() -> void:
	_form.label_width = 120.0

	assert_float(_form.get_rows()[0].label_width).is_equal(120.0)


func test_a_row_added_later_has_its_label_width() -> void:
	var row: UiFormRow = ROW.instantiate()

	_form.add_child(row)

	assert_int(_form.get_rows().size()).is_equal(2)
	assert_float(row.label_width).is_equal(80.0)


func _heading() -> Label:
	return _form.get_node("%Heading")
