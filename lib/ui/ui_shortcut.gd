class_name UiShortcut
extends Resource
## A key that does something, for a panel to list: the key, what it does in a word or
## two, and the action it stands for, by which its owner says it is held. ARC-21, PLAT-11.

## The key, as it is written on a keyboard.
@export var key: String = ""
## What the key does.
@export var words: String = ""
## The action the key stands for.
@export var action: StringName = &""
