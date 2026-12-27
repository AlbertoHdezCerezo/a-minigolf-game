class_name SkyShapeFactory
extends RefCounted
## Makes the shape of a sky of the kind asked for: each kind is a class of its own (see
## SkyShapeConfig), and this is the one place that knows which.

## The kinds of shape by the word a file names them with, in the order they are offered.
const KINDS: Dictionary[String, SkyShapeConfig.Kind] = {
	"bands": SkyShapeConfig.Kind.BANDS,
	"arcs": SkyShapeConfig.Kind.ARCS,
	"rays": SkyShapeConfig.Kind.RAYS,
}

## The settings every kind of shape has.
static var _shared: PackedStringArray = _names_of(BandsSkyShapeConfig.new())


## A new shape of [param kind], with its settings as they come.
static func of_kind(kind: SkyShapeConfig.Kind) -> SkyShapeConfig:
	match kind:
		SkyShapeConfig.Kind.ARCS:
			return ArcsSkyShapeConfig.new()
		SkyShapeConfig.Kind.RAYS:
			return RaysSkyShapeConfig.new()
		_:
			return BandsSkyShapeConfig.new()


## A new shape of the kind a file calls [param word], or null when there is no such kind.
static func named(word: String) -> SkyShapeConfig:
	if not KINDS.has(word):
		return null
	return of_kind(KINDS[word])


## The word a file names the kind of [param shape] with.
static func word_of(shape: SkyShapeConfig) -> String:
	return KINDS.find_key(shape.get_kind())


## A new shape of [param kind] that keeps what [param shape] shares with it: its name and
## the settings every kind has. What only the new kind has is as it comes.
static func as_kind(shape: SkyShapeConfig, kind: SkyShapeConfig.Kind) -> SkyShapeConfig:
	var made: SkyShapeConfig = of_kind(kind)
	made.resource_name = shape.resource_name
	for setting: String in _shared:
		made.set(setting, shape.get(setting))
	return made


static func _names_of(shape: SkyShapeConfig) -> PackedStringArray:
	var names: PackedStringArray = []
	for setting: Dictionary in ConfigValues.settings_of(shape):
		var name: String = setting["name"]
		names.append(name)
	return names
