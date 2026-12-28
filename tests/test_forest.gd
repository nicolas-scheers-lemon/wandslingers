extends SceneTree
## The forest behind the garden: the trail, the mushrooms, the wisp, and a clear way into the cave.

var game: Game
var me: Player
var failed := 0


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7797
	root.add_child(game)
	await create_timer(0.5).timeout
	me = game.local_player()
	var lair: Lair = game.arena
	var woodland := game.keeper.garden.woodland
	me.is_local = false
	me.set_physics_process(false)

	# Nothing in front of the rune room, or inside it
	var hill := lair.find_child("Hill", true, false)
	var hall := AABB(Vector3(-9, 0, -8.2), Vector3(18, 5, 16))
	var way_in := AABB(Vector3(4.9, 0.4, -12.0), Vector3(2.2, 2.2, 4.5))
	var seat := AABB(LairGrounds.BENCH + Vector3(-0.8, 0.5, -0.7), Vector3(0.9, 0.9, 1.4))
	var chamber := AABB(Lair.CAVE + Vector3(-3.6, 0.2, -3.6), Vector3(7.2, 3.8, 7.2))
	var bad := ""
	var parts := 0
	for part: Node in hill.get_children():
		if not part is MeshInstance3D:
			continue
		parts += 1
		var boxes: Array[AABB] = []
		if part.name == "Land":  # triangle by triangle, as it goes over the cave
			var corners: PackedVector3Array = part.mesh.get_faces()
			for i in range(0, corners.size(), 3):
				boxes.append(AABB(corners[i], Vector3.ZERO).expand(corners[i + 1]).expand(corners[i + 2]))
		else:
			boxes.append(part.global_transform * part.get_aabb())
		for box in boxes:
			for room: AABB in [hall, way_in, seat, chamber]:
				if box.intersects(room):
					bad += "%s in %s; " % [box, room]
	_check("the hill stays out of the hall, the cave and the cat's bench (%d parts) %s" % [parts, bad], parts > 15 and bad == "")
	me.jump_to(Vector3(6, 0.05, -5.0))
	await _walk(Vector3(6, 0, -11.5))
	_check("you can walk into the rune room", me.global_position.z < -11.0)

	# The trail, on foot from the garden
	me.jump_to(Vector3(-11.0, 0.05, -23.5))
	var stuck := ""
	for point in LairForest.TRAIL:
		await _walk(point)
		if _flat(me.global_position, point) > 0.5 or me.global_position.y > 0.6:
			stuck += "%s at %s; " % [point, me.global_position.snapped(Vector3.ONE * 0.1)]
	_check("the whole trail can be walked %s" % stuck, stuck == "")
	for place: Array in [["stone circle", LairForest.TRAIL[3], LairForest.CIRCLE + Vector3(2.4, 0, 0.4)], ["hollow tree", LairForest.TRAIL[8], LairForest.HOLLOW]]:
		me.jump_to(place[1] + Vector3.UP * 0.05)
		await _walk(place[2])
		_check("you can get into the %s (%s)" % [place[0], me.global_position.snapped(Vector3.ONE * 0.1)], _flat(me.global_position, place[2]) < 0.9)
	var escaped := ""
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		for from: Vector3 in [LairForest.TRAIL[3], LairForest.TRAIL[5], LairForest.TRAIL[7]]:
			me.jump_to(from + Vector3.UP * 0.05)
			await _walk(from + way * 70.0, 260)
			if LairCliffs.DOWNS.grow(3.0).has_point(me.global_position) and absf(me.global_position.x) < 4.0:
				continue  # over the downs, to the sea
			if not LairForest.WOODS.grow(0.5).has_point(Vector2(me.global_position.x, me.global_position.z)):
				escaped += str(me.global_position)
	_check("the brambles keep you in %s" % escaped, escaped == "")

	# Over the top: shoved hard while high in the air, and by teleport
	escaped = ""
	for from: Vector3 in [Vector3(-18, 0, -12), Vector3(-12, 0, -23), Vector3(-5, 0, -18), LairForest.TRAIL[3], LairForest.TRAIL[5], LairForest.TRAIL[7], Vector3(-9, 9.0, -8.8)]:
		for i in 8:
			var way := Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
			me.jump_to(from + Vector3.UP * 7.0)
			me.push(way * 60.0)
			for k in 90:
				me._move(way, 1.0 / 60.0)
				if k % 6 == 5:
					await physics_frame
			var end := me.global_position
			if not (_allowed(end) or game.arena.strayed(end) or end.distance_to(game.arena.confine(end)) <= 2.0) or end.y < -0.5:  # the owl knows, and there is ground
				escaped += "%s from %s; " % [end.snapped(Vector3.ONE * 0.1), from]
			me.jump_to(from + Vector3.UP * 0.05)
			me.rotation.y = TAU * i / 8.0
			for pitch: float in [-0.25, 0.0, 0.35]:
				me.pivot.rotation.x = pitch
				me.camera.force_update_transform()
				var spot := me.blink_target(40.0)
				if not _allowed(spot):
					escaped += "teleport to %s from %s; " % [spot.snapped(Vector3.ONE * 0.1), from]
	_check("no jump or shove loses you, no teleport gets you out %s" % escaped, escaped == "")
	me.pivot.rotation.x = 0.0

	# The world is there wherever you stand and whichever way you look
	var gone := ""
	var spots: Array[Vector3] = [LairForest.HOLLOW + Vector3(3.4, 0, 0), LairForest.HOLLOW + Vector3(2.5, 0, 3.5), LairForest.HOLLOW + Vector3(3, 0, -3.5)]
	for x in range(-35, 6, 4):
		for z in range(-65, -28, 4):
			spots.append(Vector3(x, 0, z))
	for x in range(-20, -1, 3):
		for z in range(-26, -9, 3):
			spots.append(Vector3(x, 0, z))
	for spot in spots:
		me.jump_to(spot + Vector3.UP * 0.05)
		for i in 4:
			me.rotation.y = TAU * i / 4.0
			for k in 3:  # the camera needs a moment to notice walls
				await physics_frame
			await process_frame
			lair._outside = 0.9
			lair._breathe(0.1)
			if not lair._outdoors.visible or lair._outside < 0.95:
				gone += "%s camera %s; " % [spot, me.camera.global_position.snapped(Vector3.ONE * 0.1)]
	_check("the world is there on all %d spots outside %s" % [spots.size(), gone], gone == "")
	for spot: Vector3 in [Vector3(6, 1.5, -13), Vector3(2, 1.5, -14), Vector3(0, 1.5, 0), Vector3(0, -4, 0)]:
		_check("but %s is indoors" % spot, not LairGrounds.is_outside(spot))

	# Mushrooms
	for cap in LairForest.BOUNCERS:
		me.jump_to(cap[0] + Vector3.UP * (cap[1] + 0.6))
		var high := 0.0
		for i in 80:
			me._move(Vector3.ZERO, 1.0 / 60.0)
			await physics_frame
			if i > 25:
				high = maxf(high, me.global_position.y)
		_check("the mushroom at %.1f m bounces you to %.1f m" % [cap[1], high], high > cap[1] + 1.8)

	var branch := Transform3D(Basis.from_scale(Vector3(3, 1.5, 3)), Vector3(-9.5, 7, -65))
	_check("no tree hangs over a mushroom", LairForest._over_a_mushroom([branch]) and not LairForest._over_a_mushroom([branch.translated(Vector3(-15, 0, 0))]))

	# The wisp's way round the trees, between all its hiding places
	var began := Time.get_ticks_usec()
	woodland._map_air()
	print("mapping the air took %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	var closest := INF
	var lost := ""
	for a in Woodland.HIDEOUTS:
		for b in Woodland.HIDEOUTS:
			if a == b:
				continue
			var way := woodland.route(a, b)
			if way.size() < 3 or _flat(way[-1], b) > 1.0:
				lost += "%s to %s; " % [a, b]
			for i in way.size() - 1:
				for part: float in [0.0, 0.5]:
					var at := way[i].lerp(way[i + 1], part)
					for trunk in lair.trunks:
						closest = minf(closest, _flat(at, trunk))
	_check("the wisp always finds a way %s" % lost, lost == "")
	_check("and never touches a tree (%.2f m from the middle of a trunk)" % closest, closest > 0.95)

	# The frog
	var frog := game.keeper.garden.frog
	me.jump_to(LairGrounds.POND + Vector3(0, 0, 9))
	await create_timer(0.2).timeout
	var first := frog.at
	me.jump_to(frog.perches[first] + Vector3(1.0, 0, 1.0))
	await create_timer(0.7).timeout
	_check("the frog hops off when you come near", frog.at != first or frog.under)
	var dived := false
	for i in 40:
		me.jump_to(frog._body.position * Vector3(1, 0, 1) + Vector3(0.6, 0, 0))
		await create_timer(0.1).timeout
		dived = dived or frog.under
	_check("chase it and it dives", dived and not frog._body.visible)
	me.jump_to(LairGrounds.POND + Vector3(0, 0, 9))
	await create_timer(3.4).timeout
	_check("and comes up when you are gone", not frog.under and frog._body.visible)

	# The wisp
	Woodland.spot = 0  # walking the trail led it on
	Woodland.hops = Woodland.HOPS
	Woodland.back_at = 0
	for coin in lair.get_children().filter(func(n: Node) -> bool: return n is Coin):
		coin.queue_free()  # and may have paid already
	var coins := game.profile.coins
	me.jump_to(Vector3(-5.4, 0, -4.0))
	await create_timer(0.3).timeout
	_check("the wisp waits at the gate", woodland._wisp.visible and Woodland.spot == 0 and Woodland.hops == Woodland.HOPS)
	var visited: Array[int] = []
	var start := Time.get_ticks_msec()
	while Woodland.back_at < Time.get_ticks_msec() and Time.get_ticks_msec() - start < 30000:
		if visited.is_empty() or visited[-1] != Woodland.spot:
			visited.append(Woodland.spot)
		me.jump_to(Woodland.HIDEOUTS[Woodland.spot])
		await create_timer(0.1).timeout
	_check("it leads you past %s in %d s" % [visited, (Time.get_ticks_msec() - start) / 1000], visited.size() == Woodland.HOPS and visited[0] == 0)
	await create_timer(0.1).timeout
	_check("then it is gone for a while", not woodland._wisp.visible and not woodland.allows(Woodland.spot))
	var last := Woodland.HIDEOUTS[visited[-1]]
	await create_timer(1.4).timeout
	for ring: float in [0.8, 1.8]:
		for i in 8:
			me.jump_to(last + Vector3(sin(TAU * i / 8.0), 0.02, cos(TAU * i / 8.0)) * ring)
			await create_timer(0.25).timeout
	_check("and leaves %d coins" % (game.profile.coins - coins), game.profile.coins - coins == Woodland.WISP_COINS)
	var state := game.keeper.garden.state()
	var back := Woodland.back_at
	Woodland.back_at = 0
	Garden.adopt(state)
	_check("a friend finds the wisp gone too", absi(Woodland.back_at - back) < 50)
	quit(1 if failed else 0)


## Inside the house or its fence, in the cave, in the forest or on the roof.
func _allowed(where: Vector3) -> bool:
	return (game.arena.confine(where) - where).length() < 0.05 and where.y > Lair.CELLAR - 0.1


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _walk(to: Vector3, most := 240) -> void:
	for i in most:
		var way := (to - me.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return
		me._move(way.normalized(), 1.0 / 60.0)
		if i % 4 == 3:  # four steps at a time, to be done sooner
			await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += 0 if ok else 1
