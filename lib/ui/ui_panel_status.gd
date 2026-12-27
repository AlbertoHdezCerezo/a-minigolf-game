class_name UiPanelStatus
extends Resource
## What a panel of the UI shows, kept apart from the panel: whoever holds it reads it,
## sets it and saves it, and the panel draws what it says. A panel with more to say
## extends it. Every change is announced. ARC-21.

## Whether the panel is shown.
@export var is_open: bool = false:
	set(value):
		is_open = value
		emit_changed()
