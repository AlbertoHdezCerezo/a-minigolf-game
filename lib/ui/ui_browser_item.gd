class_name UiBrowserItem
extends RefCounted
## One thing a browser panel lists: what it is called, a quieter line about it, the tags a
## filter keeps it by and its picture. A plain value: each kind of thing listed (a tile, a
## biome, a level) has a class of its own that extends it and fills it from that thing.
## ARC-21.

## What every signal and status names it by.
var id: StringName = &""
## Its name: the tip of its picture, and what the details call it. The search looks here.
var title: String = ""
## A quieter line under its name in the details.
var note: String = ""
## What it is kept by: a filter shows the items that carry its tag.
var tags: Array[StringName] = []
## Its picture.
var picture: Texture2D
