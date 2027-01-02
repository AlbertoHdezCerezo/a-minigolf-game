class_name PackedShot
extends RefCounted
## A recorded shot in few bytes, to the millimetre and the millisecond: the times of all its points,
## then all their x, y and z. Bumps and flights happen where the ball was, so each is told from the
## point at that moment. RULE-08, RULE-09, ARC-43.

const _PER_UNIT: float = 1000.0
const _LIMIT: int = int(ShotRecordingFormat.MAX_NUMBER * _PER_UNIT)
## In place of a number that is too large, or none: a reader refuses it.
const _OUT_OF_RANGE: int = _LIMIT * 4


## Writes [param shot].
static func write(shot: ShotRecording, writer: ByteWriter) -> void:
	var columns: Array[PackedInt64Array] = _columns_of(shot)
	writer.whole(shot.points.size())
	for column: PackedInt64Array in columns:
		writer.series(column)
	var point: int = 0
	writer.whole(shot.bumps.size())
	for bump: ShotBump in shot.bumps:
		point = _write_event(writer, columns, point, _thousandths(bump.seconds), bump.place)
		_write_place(writer, bump.normal, Vector3i.ZERO)
	point = 0
	writer.whole(shot.flights.size())
	for flight: ShotFlight in shot.flights:
		var start: int = _thousandths(flight.seconds)
		var end: int = start + _thousandths(flight.duration)
		writer.whole(start)
		point = _write_event(writer, columns, point, end, flight.landing)


## Reads the next shot of [param reader].
static func read(reader: ByteReader) -> ShotRecording:
	var shot := ShotRecording.new()
	var size: int = reader.count(ShotRecordingFormat.MAX_POINTS)
	var columns: Array[PackedInt64Array] = [reader.series(size, 0, _LIMIT)]
	for axis: int in 3:
		columns.append(reader.series(size, -_LIMIT, _LIMIT))
	if not reader.fault.is_empty():
		return shot
	for index: int in size:
		shot.times.append(columns[0][index] / _PER_UNIT)
		shot.points.append(_metres(_place_at(columns, index)))
	var point: int = 0
	for index: int in reader.count(ShotRecordingFormat.MAX_EVENTS):
		point += _read_step(reader, point, size)
		var seconds: float = _read_time(reader, _time_at(columns, point), 0)
		var place: Vector3 = _read_place(reader, _place_at(columns, point))
		shot.bumps.append(ShotBump.new(seconds, place, _read_place(reader, Vector3i.ZERO)))
	point = 0
	for index: int in reader.count(ShotRecordingFormat.MAX_EVENTS):
		var start: int = reader.whole(0, _LIMIT)
		point += _read_step(reader, point, size)
		var duration: float = _read_time(reader, _time_at(columns, point), start)
		var landing: Vector3 = _read_place(reader, _place_at(columns, point))
		shot.flights.append(ShotFlight.new(start / _PER_UNIT, duration, landing))
	return shot


## The times of the points, and then their x, y and z.
static func _columns_of(shot: ShotRecording) -> Array[PackedInt64Array]:
	var times := PackedInt64Array()
	for seconds: float in shot.times:
		times.append(_thousandths(seconds))
	var columns: Array[PackedInt64Array] = [times]
	for axis: int in 3:
		var column := PackedInt64Array()
		for point: Vector3 in shot.points:
			column.append(_thousandths(point[axis]))
		columns.append(column)
	return columns


## Writes something that happened at [param time] in [param place]: how many points after the one at
## [param from] it was, and how it differs from that point. Returns the point.
static func _write_event(
	writer: ByteWriter, columns: Array[PackedInt64Array], from: int, time: int, place: Vector3
) -> int:
	var point: int = clampi(columns[0].bsearch(time), 0, maxi(columns[0].size() - 1, 0))
	writer.whole(point - from)
	writer.whole(time - _time_at(columns, point))
	_write_place(writer, place, _place_at(columns, point))
	return point


static func _write_place(writer: ByteWriter, place: Vector3, near: Vector3i) -> void:
	for axis: int in 3:
		writer.whole(_thousandths(place[axis]) - near[axis])


static func _read_step(reader: ByteReader, point: int, size: int) -> int:
	return reader.whole(-point, maxi(size - 1, 0) - point)


## Reads a moment told from the time [param near], and returns the seconds from [param since] to it.
static func _read_time(reader: ByteReader, near: int, since: int) -> float:
	var least: int = since - near
	return (reader.whole(least, least + _LIMIT) - least) / _PER_UNIT


static func _read_place(reader: ByteReader, near: Vector3i) -> Vector3:
	var place := Vector3i.ZERO
	for axis: int in 3:
		place[axis] = reader.whole(-_LIMIT - near[axis], _LIMIT - near[axis]) + near[axis]
	return _metres(place)


## The time of the point at [param index]; 0 in a shot with no points.
static func _time_at(columns: Array[PackedInt64Array], index: int) -> int:
	return columns[0][index] if not columns[0].is_empty() else 0


## Where the point at [param index] is; the middle of the hole in a shot with no points.
static func _place_at(columns: Array[PackedInt64Array], index: int) -> Vector3i:
	if columns[1].is_empty():
		return Vector3i.ZERO
	return Vector3i(columns[1][index], columns[2][index], columns[3][index])


static func _thousandths(number: float) -> int:
	# Also false for what is not a number.
	if absf(number) <= ShotRecordingFormat.MAX_NUMBER:
		return roundi(number * _PER_UNIT)
	return _OUT_OF_RANGE


static func _metres(place: Vector3i) -> Vector3:
	return Vector3(place.x / _PER_UNIT, place.y / _PER_UNIT, place.z / _PER_UNIT)
