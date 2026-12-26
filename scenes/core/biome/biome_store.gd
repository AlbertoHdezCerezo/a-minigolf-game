class_name BiomeStore
extends FileStore
## Biome files on the disk: [BiomeConfig] keeps one as its store. What a biome file says is
## [BiomeFormat]'s business.
##
## [codeblock]
## var parsed: Parsed = BiomeConfig.store.load_from("res://resources/core/biomes/moon_harbour.json")
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The largest file that is read, in bytes: a real biome file is a fortieth of it.
const MAX_FILE_BYTES: int = 1 << 16


func _init() -> void:
	super(BiomeFormat.new(), MAX_FILE_BYTES)
