class_name GestureRecognizer
## Recognises a drawn stroke using the "$P" point-cloud method: the stroke becomes 32
## evenly spaced points, is normalised for size and position, then matched to each spell.
## It does not matter where you start or which direction you draw. Rotation does matter,
## which is what keeps V and ^ apart.

const POINTS := 32
## Average point error above which a drawing fizzles. Raise it to be more forgiving.
const MAX_ERROR := 0.155
const MIN_LENGTH := 60.0
## A curly S lies on nearly the same points as a circle. But a circle goes round, and fills at least
## 0.64 of its box even when drawn badly, while the two bends of an S cancel out: never over 0.45.
const ROUND := 0.55

static var _templates := {}  # for each spell, one or more ways to draw it


## Returns {"spell": String, "accuracy": 0..1}. The spell is "" if nothing matched.
## Only the given spells compete, so shapes may repeat between wands.
static func recognize(stroke: PackedVector2Array, spells: Array) -> Dictionary:
	var result := {"spell": "", "accuracy": 0.0, "error": INF}
	if stroke_length(stroke) < MIN_LENGTH:
		return result
	if _templates.is_empty():
		for id: String in Spells.DATA:
			_templates[id] = [_normalize(Spells.shape_points(id))]
		for way: Array in [[285.0, 285.0, 0.5], [250.0, 210.0, 0.4], [210.0, 250.0, 0.6], [190.0, 190.0, 0.5]]:
			_templates.soul_drain.append(_normalize(Spells.s_points(way[0], way[1], way[2])))
	var cloud := _normalize(stroke)
	var goes_round := _enclosed(cloud) > ROUND
	var best := ""
	for id: String in spells:
		if goes_round and id == "soul_drain" or not goes_round and Spells.is_circle(id):
			continue
		var error := _line_error(stroke) if id == "spark" else INF
		if id != "spark":
			for way: PackedVector2Array in _templates[id]:
				error = minf(error, _match(cloud, way))
		if error < result.error:
			result.error = error
			best = id
	if result.error <= MAX_ERROR:
		result.spell = best
		result.accuracy = 1.0 - result.error / MAX_ERROR
	return result


static func stroke_length(stroke: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, stroke.size()):
		total += stroke[i - 1].distance_to(stroke[i])
	return total


## A straight line at any angle: judged by how far it strays from end to end.
static func _line_error(stroke: PackedVector2Array) -> float:
	var from := stroke[0]
	var to := stroke[stroke.size() - 1]
	var span := from.distance_to(to)
	if span < 1.0 or stroke_length(stroke) > span * 1.3:
		return INF
	var stray := 0.0
	for p in stroke:
		stray = maxf(stray, p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to)))
	return stray / span * 0.7


## The part of its box that a normalised stroke goes round. Bends the other way count against it.
static func _enclosed(cloud: PackedVector2Array) -> float:
	var twice := 0.0
	for i in cloud.size():
		twice += cloud[i].cross(cloud[(i + 1) % cloud.size()])
	return absf(twice) / 2.0


static func _normalize(stroke: PackedVector2Array) -> PackedVector2Array:
	var pts := _resample(stroke)
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	# Stretch to a square so squashed shapes still work, but leave near-lines as lines.
	var longest := maxf(maxf(box.size.x, box.size.y), 0.0001)
	var size := box.size
	if minf(size.x, size.y) / longest < 0.2:
		size = Vector2(longest, longest)
	var centre := Vector2.ZERO
	for i in pts.size():
		pts[i] = (pts[i] - box.position) / size
		centre += pts[i]
	centre /= pts.size()
	for i in pts.size():
		pts[i] -= centre
	return pts


static func _resample(stroke: PackedVector2Array) -> PackedVector2Array:
	var step := stroke_length(stroke) / (POINTS - 1)
	var out := PackedVector2Array([stroke[0]])
	var travelled := 0.0
	for i in range(1, stroke.size()):
		var from := stroke[i - 1]
		var to := stroke[i]
		var segment := from.distance_to(to)
		while segment > 0.0 and travelled + segment >= step and out.size() < POINTS:
			from = from.lerp(to, (step - travelled) / segment)
			out.append(from)
			segment = from.distance_to(to)
			travelled = 0.0
		travelled += segment
	while out.size() < POINTS:
		out.append(stroke[stroke.size() - 1])
	return out


static func _match(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for start in range(0, POINTS, 4):
		best = minf(best, minf(_cloud_distance(a, b, start), _cloud_distance(b, a, start)))
	return best


static func _cloud_distance(a: PackedVector2Array, b: PackedVector2Array, start: int) -> float:
	var used := PackedByteArray()
	used.resize(POINTS)
	var total := 0.0
	var weights := 0.0
	for n in POINTS:
		var p := a[(start + n) % POINTS]
		var nearest := INF
		var index := 0
		for j in POINTS:
			if used[j] == 0:
				var d := p.distance_squared_to(b[j])
				if d < nearest:
					nearest = d
					index = j
		used[index] = 1
		var weight := 1.0 - float(n) / POINTS
		total += weight * sqrt(nearest)
		weights += weight
	return total / weights
