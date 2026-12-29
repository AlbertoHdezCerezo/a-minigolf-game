class_name UiBrowserItem
extends RefCounted
## One thing a browser panel lists: what it is called, a quieter line about it, the tags a
## filter keeps it by and its picture. A plain value: each kind of thing listed (a tile, a
## biome, a level) has a class of its own that extends it and fills it from that thing.
## ARC-21.

## What every signal and status names it by.
var id: StringName = &""
## Its name: the tip of its picture, and what the details call it. The search looks here,
## so it is in the words of the language, not a key. The note and the state can be keys.
var title: String = ""
## A quieter line under its name in the details.
var note: String = ""
## What it is kept by: a filter shows the items that carry its tag.
var tags: Array[StringName] = []
## Its picture.
var picture: Texture2D
## Whether it can be copied and deleted from where it is listed: a list with names has a
## button for each at the right of its name.
var can_be_copied: bool = false
var can_be_deleted: bool = false
## Whether it has changes not kept yet: a list with names marks it.
var is_changed: bool = false
## A word or two on the state it is in, shown as a tag beside its name in the details, in
## place of its note there: "In use", "Not saved". None, and it has no tag.
var state: String = ""
## Whether that state is a good one, said by the tag's dot.
var is_state_positive: bool = false
## Whether the panel counts it: not one that stands for something else, as making a new one.
var is_counted: bool = true
