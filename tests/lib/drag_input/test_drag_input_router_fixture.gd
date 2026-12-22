extends DragInputRouter
## A DragInputRouter on a clock the test sets, so double presses, taps and speeds don't depend on
## how fast the test runs. Test double for time only.

## The time the router reads, in seconds.
var time: float = 100.0


func _now() -> float:
	return time
