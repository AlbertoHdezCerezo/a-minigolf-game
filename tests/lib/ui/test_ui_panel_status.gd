extends GdUnitTestSuite
## UiPanelStatus: a panel starts shut, and opening or shutting it is announced. ARC-21.

var _status: UiPanelStatus
var _changes: Array[bool] = []


func before_test() -> void:
	_status = UiPanelStatus.new()
	_changes = []
	_status.changed.connect(func() -> void: _changes.append(true))


func test_a_panel_starts_shut() -> void:
	assert_bool(_status.is_open).is_false()


func test_opening_it_is_announced() -> void:
	_status.is_open = true

	assert_int(_changes.size()).is_equal(1)
