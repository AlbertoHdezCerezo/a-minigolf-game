class_name WindConfig
extends EditableConfig
## The wind of a level. The flag shows it: it points the way the wind blows and waves more the
## harder it blows. SCN-05, ARC-05, ARC-10.

## Direction the wind blows from, turned around the vertical axis like the sun's: 0° is from
## +Z, 90° from +X. The flag points the other way.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = -90.0
## How hard the wind blows: 0 is still air, 1 a steady breeze.
@export_range(0.0, 3.0, 0.01) var strength: float = 1.0
