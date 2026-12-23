extends PinchDetector
## A PinchDetector on a clock the test sets, so the pace of the wheel doesn't depend on how
## fast the test runs. Test double for time only.

## The time the detector reads, in seconds.
var time: float = 100.0


func _now() -> float:
	return time
