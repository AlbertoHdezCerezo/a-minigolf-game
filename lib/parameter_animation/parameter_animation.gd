@abstract class_name ParameterAnimation
extends RefCounted
## A parameter that is animated: a number with a place it is going to. It can be sent elsewhere
## at any moment, halfway too, and goes on from where it is. Each kind moves it in its own way:
## a [Glide] takes a set time, and a [Spring] is pulled. ARC-01.

## Where it is now. Only read it: [method animate_value] changes it.
var value: float = 0.0
## Where it is going.
var target: float = 0.0

## Puts it at [param to] at once, at rest. A kind that can take its time adds a duration.
@abstract func animate_value(to: float) -> void

## Whether it is still on its way.
@abstract func is_moving() -> bool
