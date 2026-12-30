extends GdUnitTestSuite
## Duplicator: a copy has every attribute of the original and shares none that changes; an
## attribute with an entry is made by it, and one that would be shared is an error.


## A value with one of each kind of attribute.
class Note:
	extends RefCounted
	static var copied_by: Dictionary[StringName, Callable] = {
		&"pages":
		func(note: Note) -> Array[Page]:
			var copies: Array[Page] = []
			for page: Page in note.pages:
				copies.append(Page.new(page.words + "!"))
			return copies
	}
	var name: String = ""
	var marks: Array[int] = []
	var weights := PackedInt32Array()
	var places: Dictionary[Vector2i, bool] = {}
	var ink: Gradient
	var wind: Weather
	var pages: Array[Page] = []


## A resource of ours, with another in it and a value that is not exported.
class Weather:
	extends Resource
	@export var tint: Gradient
	var force: float = 0.0


class Page:
	extends RefCounted
	var words: String

	func _init(says: String = "") -> void:
		words = says


## A value that does not say how what it holds is copied.
class Binder:
	extends RefCounted
	var pages: Array[Page] = []
	var by_name: Dictionary[StringName, Page] = {}
	var cover: Page = Page.new()
	var loose: Array = [Page.new()]
	var piles: Array[Array] = [[Page.new()]]
	var by_page: Dictionary[Page, bool] = {}


var _note: Note


func before_test() -> void:
	_note = Note.new()
	_note.name = "First"
	_note.marks = [1, 2]
	_note.places = {Vector2i.ONE: true}
	_note.ink = Gradient.new()
	_note.pages = [Page.new("Hello")]


func test_a_copy_has_what_the_original_has() -> void:
	var copy: Note = Duplicator.duplicate_of(_note)

	assert_str(copy.name).is_equal("First")
	assert_array(copy.marks).is_equal([1, 2])
	assert_dict(copy.places).is_equal({Vector2i.ONE: true})


func test_a_copy_shares_no_list_and_no_resource() -> void:
	var copy: Note = Duplicator.duplicate_of(_note)
	copy.marks.append(3)
	copy.weights.append(3)
	copy.places.clear()

	assert_array(_note.marks).is_equal([1, 2])
	assert_int(_note.weights.size()).is_equal(0)
	assert_dict(_note.places).is_equal({Vector2i.ONE: true})
	assert_object(copy.ink).is_not_null().is_not_same(_note.ink)


func test_a_resource_of_ours_is_copied_whole_with_the_ones_in_it() -> void:
	_note.wind = Weather.new()
	_note.wind.tint = Gradient.new()
	_note.wind.force = 0.5

	var copy: Note = Duplicator.duplicate_of(_note)

	assert_float(copy.wind.force).is_equal(0.5)
	assert_object(copy.wind.tint).is_not_null().is_not_same(_note.wind.tint)


func test_an_attribute_with_an_entry_is_made_by_it_from_the_original() -> void:
	var copy: Note = Duplicator.duplicate_of(_note)

	assert_str(copy.pages[0].words).is_equal("Hello!")


func test_a_change_asked_for_goes_before_the_entry_of_the_class() -> void:
	var none: Array[Page] = []

	var copy: Note = Duplicator.duplicate_of(
		_note, {&"pages": func(_original: Note) -> Array[Page]: return none}
	)

	assert_array(copy.pages).is_empty()


func test_the_name_of_a_resource_is_copied() -> void:
	var palette := ColourPalette.new()
	palette.resource_name = "Dusk"

	var copy: ColourPalette = Duplicator.duplicate_of(palette)

	assert_str(copy.resource_name).is_equal("Dusk")


func test_one_can_be_made_to_say_the_same_as_another() -> void:
	var other := Note.new()

	Duplicator.copy_onto(other, _note)

	assert_str(other.name).is_equal("First")


func test_an_object_that_would_be_shared_is_an_error(
	attribute: StringName,
	_test_parameters := [[&"pages"], [&"by_name"], [&"cover"], [&"loose"], [&"piles"], [&"by_page"]]
) -> void:
	var binder := Binder.new()
	var copy := Binder.new()
	var others: Dictionary[StringName, Callable] = {}
	for name: StringName in [&"pages", &"by_name", &"cover", &"loose", &"piles", &"by_page"]:
		if name != attribute:
			others[name] = func(original: Binder) -> Variant: return original.get(name)

	await (
		assert_error(func() -> void: Duplicator.copy_onto(copy, binder, others))
		. is_push_error(" does not say how its %s are copied." % attribute)
	)
