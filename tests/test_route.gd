extends SceneTree
## godot --headless --path . -s tests/test_route.gd
## The Monkey Road on paper: 400 roads, and every jump in them can be made without magic.

var failed := false


func _initialize() -> void:
	var worst := 0.0
	var bad := ""
	var ways := {}
	var crossed := 0
	var highest := 0.0
	var longest := 0.0
	for n in 400:
		var road := MonkeyRoute.make(n)
		var tip := Vector3.INF
		var used := {}
		var last_z := INF
		for leg in road.legs:
			for piece: Dictionary in leg.pieces:
				used[piece.kind] = true
				if tip != Vector3.INF and not piece.at.is_equal_approx(tip):
					bad = "road %d has a hole before %s" % [n, piece.kind]
				tip = piece.tip
				if piece.tip.z > last_z:
					crossed += 1
				last_z = piece.tip.z
				var strain := _strain(piece)
				if strain > worst:
					worst = strain
					if strain > 1.0:
						bad = "road %d, %s: %.2f of what you can jump" % [n, piece.kind, strain]
		if used.size() < 17:
			bad = "road %d only has %s" % [n, used.keys()]
		ways[str(road.legs[1].pieces[0].kind) + str(road.legs[1].pieces[1].kind) + str(road.legs[0].deck.neon)] = true
		highest = maxf(highest, tip.y)
		longest = maxf(longest, -tip.z)
	_check("every jump can be made (the worst is %.2f of what you can) %s" % [worst, bad], bad == "")
	_check("the road never turns back on itself", crossed == 0)
	_check("they all begin differently (%d ways)" % ways.size(), ways.size() > 60)
	_check("up to %.0f m high and %.0f m long" % [highest, longest], highest > 40.0 and highest < 120.0 and longest < 950.0)
	# The same hurdle twice is never quite the same: neither how many steps, nor how they lie, nor how they move
	var shapes := {}
	var counts := {}
	for n in 100:
		for leg in MonkeyRoute.make(n).legs:
			for piece: Dictionary in leg.pieces:
				if piece.kind in MonkeyRoute.HURDLES:
					var what: String = piece.kind + (" neon" if piece.neon else " old")
					shapes.get_or_add(what, {})[str(piece.plats) + str(piece.get("winds", "")) + str(piece.traps)] = true
					counts.get_or_add(what, {})[piece.plats.size() + piece.get("winds", []).size() + (piece.traps[0].signs.size() if piece.kind == "train" else 0)] = true
	_check("no hurdle comes twice: %s" % [counts.keys().map(func(k: String) -> String: return "%s %d-%d" % [k, counts[k].keys().min(), counts[k].keys().max()])],
		counts.size() == 26 and counts.values().all(func(c: Dictionary) -> bool: return c.size() > 1) and shapes.values().all(func(c: Dictionary) -> bool: return c.size() > 20))
	var alike := true
	var differs := true
	for n in 60:
		var before := {}
		for leg in MonkeyRoute.make(n).legs:
			for piece: Dictionary in leg.pieces:
				var steps: Array = piece.plats.filter(func(p: Dictionary) -> bool: return p.look == "step")
				alike = alike and steps.all(func(p: Dictionary) -> bool: return p.get("shape", "") == piece.shape)
				if before:
					differs = differs and before.floor != piece.floor and before.tint != piece.tint
				before = piece
	_check("all of a hurdle looks alike", alike)
	_check("and nothing like the one before it", differs)
	var a := MonkeyRoute.make(7)
	var b := MonkeyRoute.make(7)
	_check("the same number gives the same road", str(a.legs) == str(b.legs))
	_check("with three yards, three springs and three bosses", ["yard", "spring", "boss"].all(func(k: String) -> bool: return a.legs.filter(func(l: Dictionary) -> bool: return l.deck.kind == k).size() == 3))
	_check("old Japan and Shibuya take turns", a.legs[1].deck.neon != a.legs[4].deck.neon and a.legs[7].deck.neon != a.legs[8].deck.neon)
	quit(1 if failed else 0)


## The hardest gap of a piece, as a share of what a careful jump reaches. A moving platform counts where it comes closest.
func _strain(piece: Dictionary) -> float:
	var most := 0.0
	if piece.kind == "train":
		return _strain_of_train(piece)
	if piece.kind == "updraft":
		return _strain_of_wind(piece)
	var from := Rect2(-1.0, 0.0, 2.0, 2.0)  # the end of the piece before it
	var high := 0.0
	var push := Player.JUMP
	var first := true
	var i := 0
	while i < piece.plats.size():
		var plat: Dictionary = piece.plats[i]
		var turning: bool = plat.get("moves", "") in ["round", "over"]
		var spot: Vector3 = plat.at
		if turning and first:
			return _strain_of_wheels(piece)
		var box := _box(spot, plat.size)
		var gap := _apart(from, box)
		if i > 0 and not turning and (plat.has("shape") or piece.plats[i - 1].has("shape")):  # its corners may be missing
			var last: Dictionary = piece.plats[i - 1]
			gap = maxf(gap, _between(last, plat, last.at if last.get("moves", "") != "slide" else Vector3(from.get_center().x, 0, from.get_center().y)))
		if plat.look == "path" and i > 0:  # they lie at an angle
			gap = _between(piece.plats[i - 1], plat, piece.plats[i - 1].at)
		if plat.get("moves", "") == "slide":  # it comes towards you
			gap = minf(gap, _apart(from, _box(spot - plat.way * (1.0 if plat.way.z else 0.0), plat.size)))
		var hoist: bool = plat.look == "board" and plat.has("moves") or plat.get("lift", false)  # you get on when it is down and off when it is up
		var rise := maxf(0.0, spot.y - high - ((plat.high if plat.look == "koi" else plat.high) if hoist else 0.0))
		var can := MonkeyRoute.jump(rise, push)
		most = maxf(most, gap / can if can > 0.0 else 9.0)
		from = box
		if plat.get("moves", "") == "bob" and not hoist:  # jump when it is up, land when it is down; half of it counts either way
			rise = maxf(0.0, rise + plat.high * 0.5)
			most = maxf(most, gap / MonkeyRoute.jump(rise, push))
		if plat.get("moves", "") == "slide":
			from = _box(spot + plat.way * (1.0 if plat.way.z else 0.0), plat.size)
		high = spot.y + (plat.high if hoist and plat.look == "board" else 0.0)
		push = plat.get("throws", Player.JUMP)
		first = false
		i += 1
	return most


## On at the back while it waits, from roof to roof, and off at the front at the other end.
func _strain_of_train(piece: Dictionary) -> float:
	var most := 0.0
	var ride: Dictionary = piece.rides[0]
	var moved := {"size": piece.plats[3].size, "at": piece.plats[3].at + Vector3.FORWARD * ride.far}
	for pair: Array in [[piece.plats[0], piece.plats[1]], [piece.plats[1], piece.plats[2]], [piece.plats[2], piece.plats[3]], [moved, piece.plats[-1]]]:
		most = maxf(most, _apart(_box(pair[0].at, pair[0].size), _box(pair[1].at, pair[1].size)) / MonkeyRoute.jump(maxf(0.0, pair[1].at.y - pair[0].at.y)))
	for track in 2:  # and between two signs there is time to land
		var before := INF
		for sign_: Dictionary in piece.traps[0].signs:
			if sign_.track == track:
				if before - sign_.z < 9.0:
					return 9.0
				before = sign_.z
	return most


## An umbrella comes down 2.3 for every 6.5 you go. Whoever leaves one wind at its top must reach the next well above its foot.
func _strain_of_wind(piece: Dictionary) -> float:
	var most := 0.0
	var lands := [piece.land0, piece.land1]
	var steps: Array = piece.plats.filter(func(p: Dictionary) -> bool: return p.look == "step")
	for i in piece.winds.size():
		var wind: Dictionary = piece.winds[i]
		var next := lands.find(i + 1)
		var to: Vector3 = piece.winds[i + 1].at if next < 0 else steps[next].at
		var gap: float = Vector2(to.x - wind.at.x, to.z - wind.at.z).length() - (piece.winds[i + 1].wide * 0.5 if next < 0 else 1.0)
		var drop: float = wind.at.y - 0.8 - (to.y - MonkeyRoute.DRAUGHT + 1.5 if next < 0 else to.y)
		most = maxf(most, gap / (drop / MonkeyRoute.DRIFT * Player.SPEED * 0.9))
	return most


## On to a wheel, from one to the next if there are two, and off at the end. What matters is the best moment.
func _strain_of_wheels(piece: Dictionary) -> float:
	var wheels := {}
	for plat: Dictionary in piece.plats:
		if plat.has("hub"):
			wheels.get_or_add(plat.hub, []).append(plat)
	var out: Dictionary = piece.plats[-1]
	var rows: Array = [[{"at": Vector3(0, 0, 1), "size": Vector2(2, 2)}]] + wheels.values() + [[out]]
	var most := 0.0
	for i in rows.size() - 1:
		var least := INF
		for k in 300:
			var clock := k * 0.1
			for a: Dictionary in rows[i]:
				var from := MonkeyRoute.where(a, clock)
				for b: Dictionary in rows[i + 1]:
					var to := MonkeyRoute.where(b, clock)
					if to.y - from.y < 1.0 and to.y - from.y > -2.0:
						least = minf(least, _apart(_box(from, a.size), _box(to, b.size)) / MonkeyRoute.jump(maxf(0.0, to.y - from.y)))
		most = maxf(most, least)
	return most


## The smallest gap between two outlines.
func _between(a: Dictionary, b: Dictionary, from: Vector3) -> float:
	var least := INF
	var turn: float = atan2(b.at.x - from.x, b.at.z - from.z)
	for i in 9:
		var p := _edge(a, from, turn + (i - 4) * 0.2)
		for k in 9:
			least = minf(least, p.distance_to(_edge(b, b.at, turn + PI + (k - 4) * 0.2)))
	return least


func _edge(plat: Dictionary, at: Vector3, angle: float) -> Vector2:
	angle -= plat.get("turn", 0.0)
	var out: Vector2 = Vector2(sin(angle), cos(angle)) * MonkeyRoute.rim(plat.get("shape", ""), angle) * plat.size / 2.0
	return Vector2(at.x, at.z) + out.rotated(-plat.get("turn", 0.0))


func _box(spot: Vector3, size: Vector2) -> Rect2:
	return Rect2(Vector2(spot.x, spot.z) - size / 2.0, size)


func _apart(a: Rect2, b: Rect2) -> float:
	var x := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var z := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(x, z).length()


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
