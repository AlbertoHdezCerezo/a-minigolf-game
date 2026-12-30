class_name ShotRecordingFormat
extends JsonFormat
## A recorded shot as the progress of a level holds it: lists of plain numbers, to the millimetre
## and the millisecond. A wrong one is refused, with a reason. RULE-08, SAVE-01, SAVE-03.
##
## [codeblock]
## {
##   "points": [[0, 0.1, 0.8, 0.3], [0.05, 0.15, 0.8, 0.3]],    seconds, then x, y and z
##   "bumps": [[0.05, 0.15, 0.8, 0.3, -1, 0, 0]],               the same, then the wall's normal
##   "flights": [[0.4, 0.3, 0.6, 0.5, 0.3]]                     seconds, duration, then x, y and z
## }
## [/codeblock]

## The most points a shot may have, and the most bumps or flights.
const MAX_POINTS: int = 4096
const MAX_EVENTS: int = 256
## The largest number it may hold: seconds, or metres from the middle of the hole.
const MAX_NUMBER: float = 1.0e4

const _KEYS: Array[String] = ["points", "bumps", "flights"]
const _POINT_SIZE: int = 4
const _BUMP_SIZE: int = 7
const _FLIGHT_SIZE: int = 5
const _PRECISION: float = 0.001


## Whether [param recording] is small enough to be read again.
func can_hold(recording: ShotRecording) -> bool:
	return (
		recording.points.size() <= MAX_POINTS
		and recording.bumps.size() <= MAX_EVENTS
		and recording.flights.size() <= MAX_EVENTS
	)


## Returns [param recording] as a file holds it.
func values_of(recording: ShotRecording) -> Dictionary:
	var points: Array[Array] = []
	for index: int in recording.points.size():
		points.append(_rounded([recording.times[index]], recording.points[index]))
	var bumps: Array[Array] = []
	for bump: ShotBump in recording.bumps:
		bumps.append(_rounded([bump.seconds], bump.place, bump.normal))
	var flights: Array[Array] = []
	for flight: ShotFlight in recording.flights:
		flights.append(_rounded([flight.seconds, flight.duration], flight.landing))
	return {"points": points, "bumps": bumps, "flights": flights}


## Reads a recording from [param data], as a file holds it.
func recording_of(data: Variant) -> Parsed:
	if data is not Dictionary:
		return Parsed.refused("it is an object.")
	var source: Dictionary = data
	return _read(source)


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("it holds only %s." % ", ".join(_KEYS))
	if not _is_list_of_rows(source.get("points", []), _POINT_SIZE, MAX_POINTS):
		return Parsed.refused("points is a list of rows of %d numbers." % _POINT_SIZE)
	if not _is_list_of_rows(source.get("bumps", []), _BUMP_SIZE, MAX_EVENTS):
		return Parsed.refused("bumps is a list of rows of %d numbers." % _BUMP_SIZE)
	if not _is_list_of_rows(source.get("flights", []), _FLIGHT_SIZE, MAX_EVENTS):
		return Parsed.refused("flights is a list of rows of %d numbers." % _FLIGHT_SIZE)
	var recording := ShotRecording.new()
	for row: Array in source.get("points", []):
		recording.add_point(_at(row, 0), _place_in(row, 1))
	for row: Array in source.get("bumps", []):
		recording.bumps.append(ShotBump.new(_at(row, 0), _place_in(row, 1), _place_in(row, 4)))
	for row: Array in source.get("flights", []):
		recording.flights.append(ShotFlight.new(_at(row, 0), _at(row, 1), _place_in(row, 2)))
	return Parsed.of(recording)


## Returns [param numbers] and then the numbers of each place, rounded.
static func _rounded(numbers: Array[float], place: Vector3, normal := Vector3.INF) -> Array[float]:
	var row: Array[float] = numbers + ([place.x, place.y, place.z] as Array[float])
	if normal.is_finite():
		row.append_array([normal.x, normal.y, normal.z])
	for index: int in row.size():
		row[index] = snappedf(row[index], _PRECISION)
	return row


func _is_list_of_rows(data: Variant, size: int, most: int) -> bool:
	if data is not Array:
		return false
	var rows: Array = data
	return rows.size() <= most and rows.all(_is_row.bind(size))


func _is_row(data: Variant, size: int) -> bool:
	if data is not Array:
		return false
	var row: Array = data
	return row.size() == size and row.all(_is_number_within.bind(-MAX_NUMBER, MAX_NUMBER))


func _at(row: Array, index: int) -> float:
	return _number(row[index])


func _place_in(row: Array, first: int) -> Vector3:
	return Vector3(_at(row, first), _at(row, first + 1), _at(row, first + 2))
