class_name MonkeyRoute
extends RefCounted
## Makes up the Monkey Road: which obstacles, how far apart and which way it turns. Only numbers, so every machine gets
## the same road from the same seed. monkey_road.gd builds it, climb.gd has the rules.
##
## The road is a row of legs. Every leg is a few obstacles and then a deck: a "yard" to clear, a "spring" to rest at,
## or a "boss". The next leg only rises out of the mist once the deck is done.

const STAGES := 3
const LEGS := 3  # in a stage: up to the yard, up to the hot spring, up to the boss
const HURDLES: Array[String] = ["steps", "vanish", "movers", "ring", "beam", "drums", "tower", "scaffold"]
const DECKS := {"start": 11.0, "yard": 17.0, "spring": 15.0, "boss": 22.0}
const DRUM := 11.8  # how fast a drum throws you up
const SAFE := 0.74  # nobody jumps perfectly
const SOLID := 4.6  # how long a zebra crossing stays, of every CROSSING seconds; the last WARNS it blinks
const CROSSING := 7.0
const WARNS := 1.3

var legs: Array[Dictionary] = []  # "pieces", "deck" (the last piece), "stage"

var _rng := RandomNumberGenerator.new()
var _taste := RandomNumberGenerator.new()  # for the shapes, so they do not change where everything is
var _tip := Vector3.ZERO  # where the road ends so far
var _yaw := 0.0
var _hard := 0.0  # from 0 in the first stage to 1 in the last
var _bag: Array[String] = []
var _last := {"shape": "", "floor": 0, "tint": 0}  # how the piece before this one looks


## The same number gives the same road.
static func make(seed_: int) -> MonkeyRoute:
	var road := MonkeyRoute.new()
	road._rng.seed = seed_
	road._taste.seed = seed_ + 77
	road._lay()
	return road


## The widest gap you can jump when the other side is this much higher, from standing or from a drum.
static func jump(rise: float, push := Player.JUMP) -> float:
	var left := push * push - 2.0 * Player.GRAVITY * rise
	return Player.SPEED * SAFE * (push + sqrt(left)) / Player.GRAVITY if left > 0.0 else 0.0


## A spot in a piece, out in the world.
static func at(piece: Dictionary, spot: Vector3) -> Vector3:
	return piece.at + Basis(Vector3.UP, piece.yaw) * spot


## Where in its round a moving platform is. With "sway" it hurries at times and dawdles at others.
static func beat(plat: Dictionary, clock: float) -> float:
	return TAU * ((clock + plat.get("sway", 0.0) * sin(clock * 0.41)) / plat.get("every", 1.0) + plat.get("phase", 0.0))


## Where a platform is at this moment, as a spot in its piece.
static func where(plat: Dictionary, clock: float) -> Vector3:
	var now := beat(plat, clock)
	match plat.get("moves", ""):
		"slide": return plat.at + plat.way * sin(now)
		"loop": return plat.at + Vector3(sin(now), 0, cos(now)) * plat.wander
		"bob": return plat.at + Vector3.UP * plat.high * sin(now)
		"round": return plat.hub + Vector3(sin(now), 0, cos(now)) * plat.reach
		"over": return plat.hub + Vector3(0, -cos(now), sin(now)) * plat.reach
	return plat.at


## The chopsticks of a hungry cook: over which spot of the belt, how high above it, and how sure they are of it (0 to 1).
## Nobody knows where they go next, but every machine agrees on it.
static func stab(trap: Dictionary, clock: float) -> Dictionary:
	var round_: float = clock / trap.every + trap.phase
	var part := fposmod(round_, 1.0)
	var angle: float = lerpf(_aims(trap, floorf(round_) - 1.0), _aims(trap, floorf(round_)), smoothstep(0.0, 0.4, part))
	var high := 3.2
	if part > 0.45 and part < 0.75:
		high = lerpf(3.2, 3.9, (part - 0.45) / 0.3)
	elif part >= 0.75 and part < 0.9:
		high = lerpf(3.9, 0.0, clampf((part - 0.75) / 0.05, 0.0, 1.0))
	elif part >= 0.9:
		high = lerpf(0.0, 3.2, (part - 0.9) / 0.1)
	return {"at": trap.at + Vector3(sin(angle), 0, cos(angle)) * trap.reach, "high": high, "sure": clampf((part - 0.4) / 0.35, 0.0, 1.0) if part < 0.9 else 0.0}


static func _aims(trap: Dictionary, which: float) -> float:
	return trap.side * PI / 2.0 + (fposmod(sin(which * 12.99 + trap.phase * 78.2) * 437.58, 1.0) - 0.5) * 1.5


## How far a platform reaches from its middle in some direction (0 is towards where you came from), if its sides were at 1.
## The straight sides of every shape are where those of the square would be.
static func rim(shape: String, angle: float) -> float:
	var s := absf(sin(angle))
	var c := absf(cos(angle))
	match shape:
		"round": return 1.0
		"six", "eight":
			var side := TAU / (6.0 if shape == "six" else 8.0)
			return 1.0 / cos(fposmod(angle + side / 2.0, side) - side / 2.0)
		"cross":
			return maxf(minf(1.0 / maxf(s, 0.001), 0.62 / maxf(c, 0.001)), minf(0.62 / maxf(s, 0.001), 1.0 / maxf(c, 0.001)))
		"flower":  # five petals, one of them pointing on
			var off := fposmod(angle - PI + TAU / 10.0, TAU / 5.0) - TAU / 10.0
			return 0.62 * cos(off) + sqrt(0.2704 - pow(0.62 * sin(off), 2.0))
	return 1.0 / maxf(s, c)


## Its outline, from above.
static func corners(shape: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	var angles: Array[float] = []
	match shape:
		"six", "eight":
			var many := 6 if shape == "six" else 8
			for i in many:
				angles.append(TAU * (i + 0.5) / many)
		"round":
			for i in 24:
				angles.append(TAU * i / 24.0)
		"flower":
			for i in 40:
				angles.append(TAU * i / 40.0 + TAU / 10.0)
		"cross":
			return PackedVector2Array([Vector2(0.62, 1), Vector2(0.62, 0.62), Vector2(1, 0.62), Vector2(1, -0.62), Vector2(0.62, -0.62), Vector2(0.62, -1),
				Vector2(-0.62, -1), Vector2(-0.62, -0.62), Vector2(-1, -0.62), Vector2(-1, 0.62), Vector2(-0.62, 0.62), Vector2(-0.62, 1)])
		_:
			return PackedVector2Array([Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)])
	for angle in angles:
		points.append(Vector2(sin(angle), cos(angle)) * rim(shape, angle))
	return points


## How far a spot is outside of a platform, seen from its middle. Less than nothing: on it.
static func outside(plat: Dictionary, spot: Vector3) -> float:
	var half: Vector2 = plat.size / 2.0
	var shape: String = plat.get("shape", "")
	if shape == "":
		return maxf(absf(spot.x) - half.x, absf(spot.z) - half.y)
	var flat := Vector2(spot.x / half.x, spot.z / half.y)
	return (flat.length() - rim(shape, atan2(flat.x, flat.y))) * minf(half.x, half.y)


## Whether a stripe of a crossing is there: 1, or 0, or a half while it blinks.
static func there(plat: Dictionary, clock: float) -> float:
	var part := fposmod(clock + plat.get("phase", 0.0) * CROSSING, CROSSING)
	return 0.0 if part > SOLID else 0.5 if part > SOLID - WARNS else 1.0


## How far a green light that blinks is on its way to red, from 0 to 1.
static func fading(plat: Dictionary, clock: float) -> float:
	return (fposmod(clock + plat.get("phase", 0.0) * CROSSING, CROSSING) - (SOLID - WARNS)) / WARNS


func _lay() -> void:
	var neon := _rng.randf() < 0.5
	legs.append({"stage": 0, "pieces": [_deck("start", neon)]})
	for stage in STAGES:
		_hard = float(stage) / (STAGES - 1)
		for i in LEGS:
			var pieces: Array[Dictionary] = []
			var here := neon if stage < STAGES - 1 else neon != (i % 2 == 1)  # the last stretch goes back and forth
			for k in [2, 2, 1][i]:
				pieces.append(_hurdle(_next_hurdle(), here))
			pieces.append(_deck(["yard", "spring", "boss"][i], here))
			legs.append({"stage": stage, "pieces": pieces})
		neon = not neon
	for leg in legs:
		leg.deck = leg.pieces[-1]
	if legs[-1].deck.shape == "round":  # they sit in a row up there
		legs[-1].deck.shape = "six"
		legs[-1].deck.plats[0].shape = "six"


## Every kind once before any comes back.
func _next_hurdle() -> String:
	if _bag.is_empty():
		_bag = HURDLES.duplicate()
		for i in range(_bag.size() - 1, 0, -1):  # not shuffle(): that one does not listen to our seed
			var k := _rng.randi_range(0, i)
			var held := _bag[i]
			_bag[i] = _bag[k]
			_bag[k] = held
	return _bag.pop_back()


func _piece(kind: String, neon: bool, turn: float) -> Dictionary:
	_yaw = clampf(_yaw + turn, -1.1, 1.1)  # always onwards, so it never runs into itself
	# Everything in a piece looks alike, and nothing like the piece before it
	var shapes: Array[String] = ["", "round", "six", "eight"]
	if kind == "boss":
		shapes.erase("")
	elif kind == "spring":
		shapes = [""]
	elif kind == "vanish":  # you come there from the side, so it needs its corners
		shapes = ["", "six", "eight"]
	elif kind in HURDLES:
		shapes.append("cross" if neon else "flower")
	if shapes.size() > 1:
		shapes.erase(_last.shape as String)
	_last = {"shape": shapes[_taste.randi() % shapes.size()], "floor": (_last.floor + _taste.randi_range(1, 4)) % 5, "tint": (_last.tint + _taste.randi_range(1, 4)) % 5}
	return {"shape": _last.shape, "floor": _last.floor, "tint": _last.tint, "kind": kind, "neon": neon, "at": _tip, "yaw": _yaw, "plats": [] as Array[Dictionary], "traps": [] as Array[Dictionary], "guard": false, "luck": _rng.randi()}


func _end(piece: Dictionary, tip: Vector3) -> Dictionary:
	piece.tip = at(piece, tip)
	_tip = piece.tip
	return piece


## "at" is the middle of the top.
func _plat(piece: Dictionary, look: String, spot: Vector3, size: Vector2, more := {}) -> Dictionary:
	var plat := {"look": look, "at": spot, "size": size}
	plat.merge(more)
	var shape: String = piece.shape
	match look:
		"step", "yard", "start", "boss": pass
		"eave": shape = shape if shape in ["round", "six"] else ""
		"raft": shape = "round" if shape and not piece.neon else ""
		_: shape = ""
	if shape:
		plat.shape = shape
	piece.plats.append(plat)
	return plat


func _gap(rise := 0.0, push := Player.JUMP) -> float:
	return jump(rise, push) * _rng.randf_range(0.55 + 0.15 * _hard, 0.72 + 0.2 * _hard)


func _deck(kind: String, neon: bool) -> Dictionary:
	var piece := _piece(kind, neon, _rng.randf_range(-0.5, 0.5) if kind != "start" else 0.0)
	var wide: float = DECKS[kind]
	var gap := 0.0 if kind == "start" else 1.8
	_plat(piece, kind, Vector3(0, 0, -gap - wide / 2.0), Vector2(wide, wide))
	piece.middle = at(piece, piece.plats[0].at)
	return _end(piece, Vector3(0, 0, -gap - wide))


func _hurdle(kind: String, neon: bool) -> Dictionary:
	var piece := _piece(kind, neon, _rng.randf_range(-0.45, 0.45))
	piece.guard = kind in ["steps", "movers", "tower", "scaffold"] and _rng.randf() < 0.25 + 0.5 * _hard
	match kind:
		"steps": return _steps(piece)
		"vanish": return _vanish(piece)
		"movers": return _movers(piece)
		"ring": return _over(piece) if not neon else _round(piece)
		"beam": return _beam(piece)
		"drums": return _drums(piece)
		"scaffold": return _scaffold(piece)
	return _tower(piece)


## Stones up a hill, or the roofs of a street. Big and small, near and far, up and now and then down; some will not sit still.
func _steps(piece: Dictionary) -> Dictionary:
	var spot := Vector3.ZERO
	var half := 0.0
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var count := _rng.randi_range(6, 9)
	for i in count:
		var inside := i > 0 and i < count - 1
		var size := lerpf(2.7, 1.95, _hard) * _rng.randf_range(0.9, 1.12)
		var rise := _rng.randf_range(0.2, 1.0)
		if inside and _rng.randf() < 0.2:
			rise = -_rng.randf_range(0.3, 0.9)
		var bobs := inside and _rng.randf() < 0.28
		if bobs:
			rise = minf(rise, 0.45)
		var turn := side * _rng.randf_range(0.1, 0.85) if inside else 0.0
		side = -side if _rng.randf() < 0.7 else side
		var far := _gap(maxf(0.0, rise) + (0.35 if bobs else 0.0)) * (_rng.randf_range(0.45, 0.7) if _rng.randf() < 0.35 else 1.0)
		spot += Vector3(sin(turn), 0, -cos(turn)) * (half + far + size / 2.0) + Vector3.UP * rise
		half = size / 2.0
		_plat(piece, "step", spot, Vector2(size, size), {"moves": "bob", "high": 0.35, "every": _rng.randf_range(2.8, 5.0), "phase": _rng.randf(), "sway": 0.8} if bobs else {})
	return _end(piece, spot + Vector3.FORWARD * half)


## A zebra crossing that is only there while the light is green, or leaves on the water that sink under you.
func _vanish(piece: Dictionary) -> Dictionary:
	var z := 0.0
	var y := 0.0
	var broad := _rng.randf_range(3.5, 5.6)
	for half in 2:
		var leaf := Vector3(0, y, z)
		var reach := 0.0
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		if not piece.neon:  # no two jumps the same: a hop, then a leap, on a leaf big or small
			for i in _rng.randi_range(4, 5):
				var wide := _rng.randf_range(1.5, 2.7)
				var rise := _rng.randf_range(0.0, 0.3)
				var far := jump(rise) * (_rng.randf_range(0.2, 0.42) if i % 2 == half else _rng.randf_range(0.62, 0.8 + 0.08 * _hard))
				var turn := side * _rng.randf_range(0.1, 0.85) if i else side * 0.2
				if absf(leaf.x) > 1.6:
					turn = -signf(leaf.x) * absf(turn)
				side = -side if _rng.randf() < 0.75 else side
				leaf += Vector3(sin(turn), 0, -cos(turn)) * (reach + far + wide / 2.0) + Vector3.UP * rise
				reach = wide / 2.0
				_plat(piece, "leaf", leaf, Vector2(wide, wide), {"sinks": true, "holds": wide * 0.3 + 0.62})
			z = leaf.z - reach
			y = leaf.y
		var ripple := -_rng.randf_range(0.01, 0.028)  # the green runs along with you
		var start := _rng.randf() if half == 0 else fposmod(piece.plats[0].get("phase", 0.0) + _rng.randf_range(0.3, 0.6), 1.0)
		for i in _rng.randi_range(3, 5) if piece.neon else 0:
			var deep := _rng.randf_range(0.8, 1.7)
			z -= _rng.randf_range(0.7, 1.3) if i % 2 == half else _rng.randf_range(1.6, 2.3)
			_plat(piece, "stripe", Vector3(_rng.randf_range(-0.7, 0.7), y, z - deep / 2.0), Vector2(broad, deep), {"blinks": true, "phase": start + ripple * i})
			z -= deep
		z -= 1.6 if piece.neon else 1.3
		y += 0.5
		if half == 0:
			piece.second = piece.plats.size() + 1  # where the other half begins
		_plat(piece, "step", Vector3(0, y, z - 1.4), Vector2(3.4, 2.8))
		z -= 2.8
	return _end(piece, Vector3(0, y, z))


## Rafts on the mist, or a train line. Between them there is solid ground.
func _movers(piece: Dictionary) -> Dictionary:
	var z := 0.0
	var y := 0.0
	var long := _rng.randf() < 0.5
	var big := _rng.randf_range(0.85, 1.25)
	var broad := _rng.randf_range(4.2, 6.4)
	for i in _rng.randi_range(2, 4):
		long = not long if _rng.randf() < 0.75 else long  # this one takes you along
		var size := Vector2(2.8, 2.8) * big if not piece.neon else Vector2(3.0, 5.0) if long else Vector2(broad, 2.8)
		var far := _rng.randf_range(2.2, 4.2) if long else _rng.randf_range(2.6, 4.0)
		var gap := _rng.randf_range(1.2, 1.9)
		z -= gap + (far if long else 0.0)
		_plat(piece, "raft", Vector3(0, y + 0.2, z - size.y / 2.0), size, {"moves": "slide", "way": Vector3(_rng.randf_range(-0.7, 0.7), 0, -far) if long else Vector3.RIGHT * far,
			"every": lerpf(6.5, 4.8, _hard) * _rng.randf_range(0.85, 1.25), "phase": _rng.randf(), "sway": _rng.randf_range(0.3, 1.0)})
		z -= size.y + gap + (far if long else 0.0)
		y += _rng.randf_range(0.4, 0.9)
		var ground := _rng.randf_range(1.8, 2.8)
		_plat(piece, "step", Vector3(0, y, z - ground / 2.0), Vector2(2.4, ground))
		z -= ground
	return _end(piece, Vector3(0, y, z))


## Neon: plates on a sushi belt, going round, under the chopsticks of the cook. Often one belt hands you to the next, as two
## cogs would. The plate with the wasabi is hot.
func _round(piece: Dictionary) -> Dictionary:
	var many := _rng.randi_range(5, 7)
	var every := lerpf(16.5, 12.0, _hard) * _rng.randf_range(0.92, 1.1) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var phase := _rng.randf()
	var sway := _rng.randf_range(0.6, 1.3)
	var z := -_rng.randf_range(1.5, 2.0)
	var y := 0.35
	var dish := _rng.randf_range(2.05, 2.5)
	piece.belts = []
	for b in 1 if _rng.randf() < 0.35 * (1.0 - _hard) else 2:
		var reach := _rng.randf_range(4.1, 4.8)
		var hub := Vector3(0, y, z - 1.1 - reach)
		var hot := _rng.randi_range(0, many - 1)
		for i in many:
			var wide := dish
			_plat(piece, "plate", hub, Vector2(wide, wide), {"moves": "round", "hub": hub, "reach": reach, "every": every, "phase": float(i) / many + phase, "sway": sway})
			if i == hot:
				piece.plats[-1].throws = _rng.randf_range(8.5, 10.0)
		var cook := b == 0 or _rng.randf() < 0.3 + 0.5 * _hard
		piece.belts.append({"hub": hub, "cook": cook, "reach": reach})
		if cook:
			var pace := lerpf(3.8, 2.9, _hard) * _rng.randf_range(0.9, 1.15)
			var first := _rng.randf()
			for k in 2:
				piece.traps.append({"stab": true, "at": hub, "reach": reach, "side": signf(every) * (1.0 - 2.0 * k), "every": pace, "phase": first + 0.5 * k, "belt": b})
		z = hub.z - reach - 1.1 - _rng.randf_range(1.2, 1.5)
		y += 0.5
		every = -every
		phase = 0.5 - phase
	_plat(piece, "step", Vector3(0, y, z - 1.3), Vector2(3.0, 2.6))
	return _end(piece, Vector3(0, y, z - 2.6))


## Old: a water wheel. Its near side goes up, and you leave it at the far side. Patched up often, so no two paddles are the same.
func _over(piece: Dictionary) -> Dictionary:
	var reach := _rng.randf_range(3.4, 4.2)
	var many := _rng.randi_range(5, 6)
	var hub := Vector3(0, reach - 1.3, -1.3 - 0.95 - reach)
	var every := lerpf(19.0, 15.0, _hard) * _rng.randf_range(0.92, 1.12)
	var sway := _rng.randf_range(0.4, 0.9)
	for i in many:
		_plat(piece, "paddle", hub, Vector2(_rng.randf_range(2.6, 3.0), 1.8), {"moves": "over", "hub": hub, "reach": reach, "every": every,
			"phase": (i + _rng.randf_range(-0.12, 0.12)) / many, "sway": sway})
	var z := hub.z - reach - 0.95 - 1.4
	_plat(piece, "step", Vector3(0, hub.y + 0.7, z - 1.4), Vector2(3.2, 2.8))
	return _end(piece, Vector3(0, hub.y + 0.7, z - 2.8))


## Narrow, and something swings across it. Or two things, or for once nothing.
func _beam(piece: Dictionary) -> Dictionary:
	var z := 0.0
	var y := 0.0
	var x := 0.0
	var count := _rng.randi_range(3, 4 + roundi(_hard))
	var narrow := lerpf(1.95, 1.55, _hard) * _rng.randf_range(0.88, 1.15)
	for i in count:
		z -= _rng.randf_range(1.1, 1.9)
		y += _rng.randf_range(0.1, 0.8)
		x = _rng.randf_range(-0.9, 0.9) if i > 0 and i < count - 1 else 0.0
		var long := _rng.randf_range(4.2, 8.5)
		_plat(piece, "plank", Vector3(x, y, z - long / 2.0), Vector2(narrow, long))
		var swings: int = 0 if long < 5.0 or i > 0 and _rng.randf() < 0.2 else 2 if long > 7.4 else 1
		if i == 0:
			swings = maxi(1, swings)
		for k in swings:
			piece.traps.append({"at": Vector3(x, y + 5.0, z - long * (0.55 if swings == 1 else 0.36 + 0.42 * k)), "long": 4.1, "wide": 1.05,
				"every": lerpf(3.6, 2.9, _hard) * _rng.randf_range(0.88, 1.2), "phase": _rng.randf()})
		z -= long
	return _end(piece, Vector3(0, y, z))


## Taiko drums, or the biggest speakers in town. They throw you up, one harder than the other, and often straight on to the next.
func _drums(piece: Dictionary) -> Dictionary:
	var z := 0.0
	var y := 0.0
	var x := 0.0
	var rows: Array[int] = [2, 3]
	if _rng.randf() < 0.5:
		rows.append(1)
	if _hard > 0.4:
		rows.append(_rng.randi_range(2, 4))
	for i in range(rows.size() - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var held := rows[i]
		rows[i] = rows[k]
		rows[k] = held
	for row in rows:
		z -= _rng.randf_range(1.4, 2.0)
		y -= 0.3
		for i in row:
			var push := _rng.randf_range(9.0, 13.2)
			var wide := _rng.randf_range(2.1, 3.1) - 0.2 * _hard
			_plat(piece, "drum", Vector3(x, y, z - wide / 2.0), Vector2(wide, wide), {"throws": push})
			z -= wide
			var rise := push * push / (2.0 * Player.GRAVITY) * _rng.randf_range(0.2, 0.62)
			z -= jump(rise + 0.3, push) * _rng.randf_range(0.36, 0.55 + 0.08 * _hard)
			y += rise
			if i < row - 1:
				x = clampf(x + _rng.randf_range(-1.9, 1.9), -2.2, 2.2)
		x = clampf(x * 0.5 + _rng.randf_range(-0.6, 0.6), -1.0, 1.0)
		var ground := _rng.randf_range(2.4, 3.2)
		_plat(piece, "step", Vector3(x, y, z - ground / 2.0), Vector2(3.0, ground))
		z -= ground
	# Some of them would not wait for you: they slide past, drift in a circle, or float up and down. Never two in a row, so
	# you can always bounce on the one before until the moment is right.
	var many: int = piece.plats.filter(func(p: Dictionary) -> bool: return p.has("throws")).size()
	var sure := _taste.randi_range(0, many - 1)  # this one at least
	var number := 0
	for i in piece.plats.size():
		var drum: Dictionary = piece.plats[i]
		if not drum.has("throws"):
			continue
		var still: bool = i == 0 or not piece.plats[i - 1].has("moves")
		if still and number != sure - 1 and (number == sure or _taste.randf() < 0.4):
			var how: String = ["slide", "slide", "loop", "bob"][_taste.randi() % 4]
			drum.merge({"moves": how, "every": _taste.randf_range(3.8, 5.6) * lerpf(1.1, 0.9, _hard), "phase": _taste.randf(), "sway": _taste.randf_range(0.2, 0.7)})
			match how:
				"slide": drum.way = Vector3.RIGHT * _taste.randf_range(1.2, 2.1)
				"loop": drum.wander = _taste.randf_range(0.7, 1.1)
				"bob": drum.high = _taste.randf_range(0.35, 0.6)
		number += 1
	return _end(piece, Vector3(x, y, z))


## One and a half times round a pagoda, or up the signs of a tall building. No stairs any architect would sign for.
func _tower(piece: Dictionary) -> Dictionary:
	var out := 4.1
	var hub := Vector3(0, 0, -1.5 - 0.95 - out)
	var way := 1.0 if _rng.randf() < 0.5 else -1.0
	var many := _rng.randi_range(12, 14)
	var strides: Array[float] = [0.0]
	for i in many - 1:
		strides.append(strides[-1] + _rng.randf_range(0.7, 1.3))
	var y := 0.4
	piece.hub = hub
	for i in many:
		var inside := i > 0 and i < many - 1
		var bobs := inside and _rng.randf() < 0.22
		if i > 0:
			y += _rng.randf_range(0.45, 0.6) if bobs else _rng.randf_range(0.5, 0.95 + 0.1 * _hard)
		var angle := way * TAU * 1.5 * strides[i] / strides[-1]
		var size := _rng.randf_range(1.8, 2.1) if inside else 1.9
		_plat(piece, "eave", hub + Vector3(sin(angle), 0, cos(angle)) * (out + (size - 1.9) / 2.0) + Vector3.UP * y, Vector2(size, size),
			{"turn": angle, "moves": "bob", "high": 0.3, "every": _rng.randf_range(2.6, 4.6), "phase": _rng.randf(), "sway": 0.7} if bobs else {"turn": angle})
	piece.tall = y + 0.6
	return _end(piece, hub + Vector3(0, y, -out - 0.95))


## Bamboo scaffolding round nothing in particular: boards on the left, on the right and across, and a hoist or two that
## takes you up a storey.
func _scaffold(piece: Dictionary) -> Dictionary:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var count := _rng.randi_range(8, 10)
	var broad := lerpf(1.95, 1.65, _hard)
	var lift := _rng.randi_range(2, 3)
	var second := lift + 4 if _rng.randf() < 0.3 + 0.5 * _hard else -1
	var from := Rect2(-1.0, 0.0, 2.0, 2.0)  # what you come from, seen from above
	var y := 0.0
	for i in count:
		var last := i == count - 1
		var hoist := i == lift or i == second
		var after := i - 1 == lift or i - 1 == second
		var across := not hoist and not last and _rng.randf() < 0.25
		var size := Vector2(2.1, 2.1) if hoist else Vector2(3.2, 2.4) if last else Vector2(_rng.randf_range(4.2, 5.4), broad) if across else Vector2(broad, _rng.randf_range(2.6, 4.2))
		var x := 0.0 if hoist or last or across or i == 0 else side * _rng.randf_range(1.35, 1.9)
		side = -side
		var rise := 0.15 if hoist else _rng.randf_range(0.0, 0.3) if after else _rng.randf_range(0.35, 0.95)
		y += rise
		var far := _gap(rise) * (0.75 if hoist or after else _rng.randf_range(0.6, 1.0))
		var aside := maxf(0.0, maxf(x - size.x / 2.0 - from.end.x, from.position.x - x - size.x / 2.0))
		var ahead := sqrt(maxf(0.0, far * far - aside * aside))
		var z := from.position.y - maxf(ahead, 0.35)
		if hoist:
			var high := _rng.randf_range(1.1, 1.5)
			_plat(piece, "board", Vector3(x, y + high, z - size.y / 2.0), size, {"moves": "bob", "high": high, "every": _rng.randf_range(5.0, 6.6), "phase": _rng.randf()})
			y += high * 2.0
		else:
			_plat(piece, "board", Vector3(x, y, z - size.y / 2.0), size)
		from = Rect2(x - size.x / 2.0, z - size.y, size.x, size.y)
	return _end(piece, Vector3(0, y, from.position.y))
