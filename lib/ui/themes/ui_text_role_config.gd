class_name UiTextRoleConfig
extends EditableConfig
## What one kind of text looks like: a title, a body line, a number. It names a step of the
## type scale and a colour of the scheme, never a value of its own. ARC-20.

## Its size, as a step of the type scale.
@export var size: UiScalesConfig.TextSize = UiScalesConfig.TextSize.SM
## How heavy its strokes are: 300 is light, 400 regular, 700 bold.
@export_range(100, 900, 100) var weight: int = 300
## Extra space between its letters.
@export_range(-4, 16, 1, "suffix:px") var tracking: int = 0
## Whether its digits are all as wide, so a number that changes does not shake.
@export var has_even_digits: bool = false
## The colour of the scheme it is written in.
@export var ink: UiColourSchemeConfig.Ink = UiColourSchemeConfig.Ink.MAIN
