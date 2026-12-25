class_name GestureRecognizer
## Recognises a drawn stroke using the "$P" point-cloud method: the stroke becomes 32
## evenly spaced points, is normalised for size and position, then matched to each spell.
## It does not matter where you start or which direction you draw. Rotation does matter,
## which is what keeps V and ^ apart.

const POINTS := 32
## Average point error above which a drawing fizzles. Raise it to be more forgiving.
const MAX_ERROR := 0.155
const MIN_LENGTH := 60.0

static var _templates := {}


## Returns {"spell": String, "accuracy": 0..1}. The spell is "" if nothing matched.
## Only the given spells compete, so shapes may repeat between wands.
static func recognize(stroke: PackedVector2Array, spells: Array) -> Dictionary:
	var result := {"spell": "", "accuracy": 0.0, "error": INF}
	if stroke_length(stroke) < MIN_LENGTH:
		return result
	if _templates.is_empty():
		for id: String in Spells.DATA:
			_templates[id] = _normalize(Spells.shape_points(id))
	var cloud := _normalize(stroke)
	var best := ""
	for id: String in spells:
		var error := _line_error(stroke) if id == "spark" else _match(cloud, _templates[id])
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
