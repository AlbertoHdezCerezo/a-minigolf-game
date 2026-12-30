class_name Level
extends RefCounted
## A hole made playable: which hole, its name, how hard it is, its par and its target time, what it
## is played as, and optionally a biome and an environment of its own. The same hole can be in many
## levels. Its [member store] saves it; LevelGameLoop plays it. LVL-06, LVL-07, LVL-08, LVL-09,
## LVL-10, MODE-04, ARC-27.
##
## [codeblock]
## var parsed: Parsed = LevelLibrary.new().read(&"stair_at_dusk")
## if parsed.value == null:
##     push_error(parsed.error)
## else:
##     level_game_loop.start({LevelGameLoop.LEVEL: parsed.value})
## [/codeblock]

## Where levels are kept on the disk.
static var store := LevelStore.new()

## What it is known by: the name of its file. LevelLibrary sets it; the file does not hold it.
var id: StringName = &""
## The name people read.
var name: String = ""
## The id of the hole it plays.
var hole: StringName = &""
## How hard it is, from 1 to [constant LevelFormat.MAX_DIFFICULTY].
var difficulty: int = 1
## How many shots a good play of it takes, and how long, in seconds: what a play is measured by.
var par: int = 3
var target_seconds: float = 30.0
## What completes it, and the limits it is played under.
var mode: LevelGameMode = LevelGameMode.new()
## The id of the biome it is played in, or empty for the hole's own.
var biome: StringName = &""
## Its own sun and wind. A part it leaves out is the game's usual one, and null leaves out all.
var environment: LevelEnvironmentConfig
## Whether it is closed in Single Hole until it is completed in the Journey.
var is_locked: bool = false
