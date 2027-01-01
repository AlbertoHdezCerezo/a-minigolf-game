extends GdUnitTestSuite
## PaperNotebook: what lies under its cover has a picture only while the cover is not closed, and
## what is on the cover always has one. FRONT-06, ARC-31.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const NOTEBOOK: PackedScene = preload("res://lib/paper/notebook/paper_notebook.tscn")
const FRAME: float = 1.0 / 60.0

var _notebook: PaperNotebook


func before_test() -> void:
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_notebook = NOTEBOOK.instantiate()
	_notebook.data = NotebookData.new()
	_notebook.page_print = PaperPrint.new()
	_notebook.label_print = PaperPrint.new()
	_notebook.add_child(_notebook.page_print)
	_notebook.add_child(_notebook.label_print)
	stage.add_child(_notebook)
	add_child(stage)


func test_closed_it_has_a_picture_of_its_label_and_none_of_its_page() -> void:
	assert_bool(_has_picture(_notebook.page_print)).is_false()
	assert_bool(_has_picture(_notebook.label_print)).is_true()


func test_its_page_has_a_picture_before_the_cover_lifts() -> void:
	_notebook.cover.animate_value(1.0, 0.5, 0.2)
	_notebook.step(FRAME)

	assert_float(_notebook.cover.value).is_equal(0.0)
	assert_bool(_has_picture(_notebook.page_print)).is_true()


func test_its_page_keeps_its_picture_until_the_cover_has_closed() -> void:
	_notebook.cover.animate_value(1.0)
	_notebook.step(FRAME)
	_notebook.cover.animate_value(0.0, 0.5)

	_notebook.step(0.4)
	assert_bool(_has_picture(_notebook.page_print)).is_true()

	_notebook.step(0.2)
	assert_bool(_has_picture(_notebook.page_print)).is_false()


func test_it_arrives_open_with_the_picture_of_its_page() -> void:
	_notebook.cover.animate_value(1.0, 0.5)

	_notebook.arrive()

	assert_bool(_has_picture(_notebook.page_print)).is_true()


func _has_picture(printed: PaperPrint) -> bool:
	return printed.size != PaperStage.SMALLEST
