extends SceneTree
## godot --headless --path . -s tests/test_climb_run.gd -- <first seed> <how many> [only this kind of hurdle]
## Somebody without any magic runs the whole Monkey Road, with nothing but legs. Yards and bosses are waved through.

var game: Game
var me: Player
var climb: Climb
var failed := false
var falls := {}
var hits := 0
var only := ""
var _hop := false
var _wind := -1
var _hurt := 0.0


func _initialize() -> void:
	create_timer(1200.0).timeout.connect(quit.bind(2))
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 1
	var many := int(args[1]) if args.size() > 1 else 2
	only = args[2] if args.size() > 2 else ""
	Engine.time_scale = 10.0  # ten times as many steps a second, each as long as in the game
	Engine.physics_ticks_per_second = 600
	Engine.max_physics_steps_per_frame = 32
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7600 + first % 100
	root.add_child(game)
	await process_frame
	climb = game.climb
	for n in many:
		await _run(first + n)
	print("falls by kind: ", falls)
	quit(1 if failed else 0)


func _run(seed_: int) -> void:
	game._server_start_night(Game.CLIMB)
	while not game.round_active:
		await physics_frame
	climb._lay(seed_, 0)
	me = game.local_player()
	me.set_physics_process(false)
	me.reset_to(climb.foothold, 0.0)
	var stops := []  # {body, plat, piece, kind, leg}
	for leg in climb.road.legs.size():
		var holder: Node3D = climb.place()._legs[leg]
		for p in climb.road.legs[leg].pieces.size():
			var piece: Dictionary = climb.road.legs[leg].pieces[p]
			for i in piece.plats.size():
				stops.append({"plat": piece.plats[i], "piece": piece, "leg": leg, "body": holder.get_child(p).get_child(i)})
	var here := 0
	var last := stops.size() - 1
	if only:  # just this one, on this road
		for i in range(1, stops.size()):
			if stops[i].piece.kind == only:
				here = i - 1
				break
		if here == 0:
			return
		last = here + stops[here + 1].piece.plats.size() + 1
		climb.front = stops[here + 1].leg
		for leg in climb.front:
			climb.done[leg] = true
		climb.place().show_legs(climb.front - 1, climb.front, false)
		var spot: Vector3 = MonkeyRoute.at(stops[here].piece, stops[here].plat.at)
		if stops[here].plat.size.x > 9.0:
			spot = stops[here].piece.tip + Basis(Vector3.UP, stops[here].piece.yaw) * Vector3(0, 0, 1.5)
		climb.foothold = spot
		me.reset_to(spot, 0.0)
	var tumbles := 0
	var began := climb.clock
	var since := 0.0  # any progress
	var delta := 1.0 / 60.0
	var was_at := me.global_position
	while here < last and tumbles < (12 if only else 60) and since < 40.0:
		await physics_frame
		since += delta
		me.health = 100.0
		hits += 1 if climb._hit_until > _hurt else 0
		_hurt = climb._hit_until
		for pest: Pest in climb.pests():
			climb.server_hurt(pest, 9999.0, false, null, true)
		if me.global_position.distance_to(was_at) > 4.0:  # caught, and put back
			tumbles += 1
			if only:
				print("    fell between ", here - last + stops[last - 1].piece.plats.size() + 1, " ", stops[here].plat.look, " and ", stops[here + 1].plat.look, " from ", _about(stops[here], was_at), " to ", _about(stops[here + 1], was_at), " speed ", me.velocity.round())
			var kind: String = stops[here + 1].piece.kind + ("*" if stops[here + 1].piece.neon else "")
			falls[kind] = falls.get(kind, 0) + 1
			var least := INF
			for i in range(0, here + 1):
				var spot: Vector3 = MonkeyRoute.at(stops[i].piece, stops[i].plat.at)
				if not stops[i].plat.has("moves") and stops[i].body.is_inside_tree() and _off(stops[i], climb.foothold) < 0.2 and absf(spot.y - climb.foothold.y) < 0.5 and climb.foothold.distance_to(spot) < least:
					least = climb.foothold.distance_to(spot)
					here = i
			since = 0.0
		was_at = me.global_position
		if me.is_on_floor():
			for i in range(mini(stops.size() - 1, here + (16 if stops[here + 1].plat.has("hub") else 8)), here, -1):
				if stops[i].plat.look == "pin" and me.velocity.y > 1.0:  # on the way up through it
					continue
				if stops[i].body.is_inside_tree() and _off(stops[i], me.global_position) < 0.1 and absf(me.global_position.y - stops[i].body.global_position.y) < 0.25:
					here = i
					since = 0.0
					break
			if stops[here].plat.look == "pin" and _off(stops[here], me.global_position) > 0.3:  # knocked down a few
				for i in range(here - 1, 0, -1):
					if stops[i].piece == stops[here].piece and _off(stops[i], me.global_position) < 0.1 and absf(me.global_position.y - stops[i].body.global_position.y) < 0.25:
						here = i
						break
			var deck: Dictionary = climb.road.legs[climb.front].deck
			if stops[here].leg == climb.front and stops[here].plat.look == deck.kind and not climb.done.has(climb.front):
				climb._server_done()
				for i in 130:  # the road needs a moment to come up
					await physics_frame
					me._move(Vector3.ZERO, delta)
				was_at = me.global_position
		if here >= last:
			break
		if stops[here + 1].plat.look == "vent" and stops[here + 1].body.is_inside_tree() and _off(stops[here + 1], me.global_position) < -0.3:  # it blows you off before you stand
			here += 1
			since = 0.0
		var next: Dictionary = stops[here + 1]
		if next.piece.kind == "train" and next.plat.look != "stop" or stops[here].plat.look == "car":
			next = _coach(stops, here)
		elif next.plat.get("moves", "") in ["round", "over"] or stops[here].plat.get("moves", "") in ["round", "over"]:
			next = _wheel(stops, here)
		_steer(stops[here], next, delta)
		was_at = me.global_position
	var there := here >= last
	_check(("%s of " % only if only else "") + "road %d is done on foot in %.0f s, with %d falls and %d knocks%s" % [seed_, climb.clock - began, tumbles, hits, "" if there else " NOT: stuck before %s %s, leg %d" % [stops[here + 1].piece.kind, "neon" if stops[here + 1].piece.neon else "old", stops[here + 1].leg]], there and tumbles <= (4 if only else 12))
	if not there:
		var next: Dictionary = stops[here + 1]
		print("  at ", me.global_position, " floor ", me.is_on_floor(), " standing on ", stops[here].plat.look, " ", stops[here].body.global_position if stops[here].body.is_inside_tree() else "gone",
			", next ", next.plat.look, " ", next.body.global_position if next.body.is_inside_tree() else "gone", " off ", _off(next, me.global_position) if next.body.is_inside_tree() else 0.0, " front ", climb.front, " done ", climb.done.keys())
	hits = 0


## The train that stands here, or the next carriage, or off at the end.
func _coach(stops: Array, here: int) -> Dictionary:
	var first := here  # the platform where it began
	while stops[first].piece != stops[here + 1].piece or stops[first].plat.look != "stop":
		if stops[first].piece != stops[here + 1].piece:
			break
		first -= 1
	if stops[here].plat.look != "car":
		var best := 1
		for t in 2:
			var ride: Dictionary = stops[here + 1 + 3 * t].plat.ride
			if MonkeyRoute.ride_at(ride, climb.clock) < 0.05 and MonkeyRoute.ride_at(ride, climb.clock + 0.7) < 2.0:
				return stops[here + 1 + 3 * t]
			if MonkeyRoute.ride_at(ride, climb.clock) < MonkeyRoute.ride_at(stops[here + best].plat.ride, climb.clock):
				best = 1 + 3 * t
		return stops[here + best]
	var on: Dictionary = stops[here].plat
	return stops[here + 1] if on.car < 2 else stops[here + (4 if on.track == 0 else 1)]


func _ride(from: Dictionary, to: Dictionary, delta: float) -> bool:
	var piece: Dictionary = from.piece
	var turned := Basis(Vector3.UP, piece.yaw)
	var spot: Vector3 = (me.global_position - piece.at) * turned
	if from.plat.look != "car" or to.piece != piece:
		return false
	var ride: Dictionary = from.plat.ride
	var fast := MonkeyRoute.ride_speed(ride, climb.clock)
	var x: float = spot.x - from.plat.at.x
	var gap := _off(to, me.global_position)
	var aim := 0.0
	var walk := 1.0
	if to.plat.look == "stop" and gap > 2.3 and _off(from, me.global_position + turned * Vector3(0, 0, -0.9)) > 0.0:
		walk = 0.0
	if to.plat.look == "stop" and fast > 1.5 and _off(from, me.global_position) < -0.5:  # stay there till it stops
		walk = 0.0
	for sign_: Dictionary in piece.traps[0].signs:
		if sign_.track != from.plat.track:
			continue
		var ahead: float = spot.z - sign_.z
		var comes := (ahead - 0.55) / maxf(0.5, fast + 6.5 * walk) if fast > 0.0 else 9.0
		if fast > 1.0 and ahead > 0.0 and comes < 1.1:
			if sign_.how == "low":
				if comes < 0.22 and me.is_on_floor():
					me.jump()
			else:
				aim = 0.85 if sign_.how == "left" else -0.85
				walk = 0.0 if absf(x - aim) > 0.3 else walk
	if me.is_on_floor() and walk > 0.0 and gap < 2.3 and _off(from, me.global_position + turned * Vector3(0, 0, -0.35)) > 0.0:
		me.jump()
	me._move(turned * Vector3(clampf((aim - x) * 3.0, -1.0, 1.0), 0, -walk).limit_length(1.0), delta)
	return true


## From wind to wind, and down where they end.
func _glide(from: Dictionary, delta: float) -> bool:
	var piece: Dictionary = from.piece
	if from.plat.look != "vent":
		_wind = -1
		return false
	var half := 0 if from.plat == piece.plats[0] else 1
	var first: int = 0 if half == 0 else piece.land0
	var last: int = piece["land%d" % half]
	if _wind < first or _wind >= last + 1:
		_wind = first
	var turned := Basis(Vector3.UP, piece.yaw)
	var spot: Vector3 = (me.global_position - piece.at) * turned
	var goal: Vector3 = piece.plats[2 * half + 1].at if _wind >= last else MonkeyRoute.wind_at(piece.winds[_wind], climb.clock)
	if _wind < last and spot.y > goal.y - 1.0 and Vector2(goal.x - spot.x, goal.z - spot.z).length() < 1.0:
		var next: Dictionary = piece.winds[_wind + 1] if _wind + 1 < last else {}
		var target: Vector3 = MonkeyRoute.wind_at(next, climb.clock + 1.0) if next else piece.plats[2 * half + 1].at
		if (next.is_empty() or MonkeyRoute.blows(next, climb.clock + 0.9) > 0.0 and MonkeyRoute.blows(next, climb.clock + 1.7) > 0.0) and _clear(piece, spot, target):
			_wind += 1
	var way := (goal - spot) * Vector3(1, 0, 1)
	me._move(turned * (way * 1.5).limit_length(1.0), delta)
	return true


## Whether nothing with wings will be in the way.
func _clear(piece: Dictionary, from: Vector3, to: Vector3) -> bool:
	var flat := (to - from) * Vector3(1, 0, 1)
	for trap: Dictionary in piece.traps:
		for it: Dictionary in trap.get("flyers", []):
			for k in 14:
				var t := k * 0.1
				var me_then := from + (flat.normalized() * 6.5 * t).limit_length(flat.length()) + Vector3(0, 1.0 - 2.0 * t, 0)
				var gap := me_then - MonkeyRoute.flyer(it, climb.clock + t)
				if absf(gap.y) < 1.6 and Vector2(gap.x, gap.z).length() < 1.6:
					return false
	return true


## Which plate to get on, or whether to get off.
func _wheel(stops: Array, here: int) -> Dictionary:
	var on: Dictionary = stops[here].plat
	var piece: Dictionary = stops[here].piece if on.has("hub") else stops[here + 1].piece
	var out: Dictionary
	var hubs: Array[Vector3] = []  # a sushi bar may have two belts
	for stop: Dictionary in stops:
		if stop.piece == piece:
			if not stop.plat.has("hub"):
				out = stop
			elif stop.plat.hub not in hubs:
				hubs.append(stop.plat.hub)
	var which := hubs.find(on.hub) + 1 if on.has("hub") else 0
	if which == hubs.size():
		return out
	var best: Dictionary
	for stop: Dictionary in stops:
		if stop.piece == piece and stop.plat.has("hub") and stop.plat.hub == hubs[which]:
			# the one that is at the near side a moment from now, and not the hot one
			var soon := MonkeyRoute.where(stop.plat, climb.clock + 0.35)
			var near: Vector3 = hubs[which] + Vector3(0, 0, stop.plat.reach) if which else Vector3.ZERO
			var off := Vector2(soon.x - near.x, soon.z - near.z).length() + (99.0 if soon.y - near.y > 0.8 or soon.y - near.y < -1.3 else 0.0) + (3.0 if stop.plat.has("throws") else 0.0)
			if best.is_empty() or off < best.off:
				best = stop
				best.off = off
	return best


func _about(stop: Dictionary, at: Vector3) -> Vector3:
	return ((at - stop.body.global_position) * Basis(Vector3.UP, stop.body.global_rotation.y)).snappedf(0.1) if stop.body.is_inside_tree() else Vector3.INF


func _off(stop: Dictionary, at: Vector3) -> float:
	var local: Vector3 = (at - stop.body.global_position) * Basis(Vector3.UP, stop.body.global_rotation.y)
	return MonkeyRoute.outside(stop.plat, local)


func _steer(from: Dictionary, to: Dictionary, delta: float) -> void:
	if _ride(from, to, delta) or _glide(from, delta):
		return
	if not to.body.is_inside_tree():
		me._move(Vector3.ZERO, delta)
		return
	var goal: Vector3 = to.body.global_position
	var deck: bool = to.plat.size.x > 9.0
	if deck or to.plat.look == "plank":  # just the edge of it
		goal = MonkeyRoute.at(to.piece, to.plat.at + Vector3(0, 0, to.plat.size.y / 2.0 - 1.0))
	elif to.plat.look == "path":
		goal = to.body.global_transform * Vector3(0, 0, to.plat.size.y / 2.0 - 1.0)
	if to.plat.look == "car" and from.plat.look != "car":  # where it will stop
		goal = MonkeyRoute.at(to.piece, to.plat.at)
	if from.plat.look == "spring":  # not through the bath
		var local: Vector3 = (me.global_position - from.body.global_position) * Basis(Vector3.UP, from.body.global_rotation.y)
		if local.z > -4.6:
			goal = from.body.global_transform * Vector3(1.9, 0, 1.6 if local.x < 1.2 and local.z > 1.7 else -5.0)
	var way := (goal - me.global_position) * Vector3(1, 0, 1)
	if not me.is_on_floor() and _hop:  # over a fox, on the spot
		me._move(Vector3.ZERO, delta)
		return
	_hop = false
	if not me.is_on_floor():
		me._move((way * 1.6).limit_length(1.0), delta)
		return
	var go := true
	var rise: float = goal.y - me.global_position.y
	var gap := _off(to, me.global_position)
	var edge := _off(from, me.global_position + way.normalized() * 0.35) > 0.0
	var can := MonkeyRoute.jump(maxf(0.0, rise), from.plat.get("throws", Player.JUMP)) / MonkeyRoute.SAFE * 0.93
	if to.plat.has("moves"):
		var soon: float = MonkeyRoute.where(to.plat, climb.clock + 0.55).y - MonkeyRoute.where(to.plat, climb.clock).y
		go = gap < can * 0.8 and rise + soon < 0.75 and rise + soon > -1.6 or not edge
		if to.plat.moves == "leap":
			var up := MonkeyRoute.leap(to.plat, climb.clock)
			var later := MonkeyRoute.leap(to.plat, climb.clock + 0.75)
			go = gap < can * 0.85 and rise < 1.05 and rise > -1.6 and (up == 1.0 and later == 1.0 or to.plat.lift and up == 0.0 and later < 0.1) or not edge
		if to.plat.moves == "ride":
			go = gap < 3.6 and absf(MonkeyRoute.ride_speed(to.plat.ride, climb.clock)) < 0.1 and MonkeyRoute.ride_at(to.plat.ride, climb.clock + 0.8) < 1.0 or not edge
		if to.plat.moves == "over" and not from.plat.has("moves"):  # not with the paddle before it still in your face
			for other: Dictionary in to.piece.plats:
				var spot := MonkeyRoute.where(other, climb.clock + 0.2) if other.has("moves") and other != to.plat else Vector3.DOWN * 99.0
				if spot.y > 0.75 and spot.y < 3.2 and spot.z > to.plat.hub.z:
					go = false
	elif from.plat.has("moves"):
		go = gap < can * 0.85 and rise < 1.05 or not edge and not from.plat.moves in ["round", "over"]
	elif to.plat.has("blinks") and not from.plat.has("blinks"):  # at a fresh green light
		go = MonkeyRoute.there(to.plat, climb.clock) == 1.0 and fposmod(climb.clock + to.plat.phase * MonkeyRoute.CROSSING, MonkeyRoute.CROSSING) < 0.6 or not edge
	for trap: Dictionary in to.piece.traps + from.piece.traps:
		if trap.has("signs") or trap.has("flyers"):
			continue
		if trap.has("balls"):  # not into one
			var piece: Dictionary = to.piece if trap in to.piece.traps else from.piece
			for t: float in [0.15, 0.35, 0.55]:
				var there: Vector3 = (me.chest_position().lerp(goal + Vector3.UP, t * 1.2) - piece.at) * Basis(Vector3.UP, piece.yaw)
				if climb.place().rides.hit_by_ball(trap, there, climb.clock + t) != Vector3.ZERO:
					go = false
			continue
		var spot: Vector3 = MonkeyRoute.at(to.piece if trap in to.piece.traps else from.piece, trap.at)
		if trap.has("rolls"):
			for row in MonkeyRoute.rolls(trap, climb.clock):
				var piece: Dictionary = to.piece if trap in to.piece.traps else from.piece
				var here := MonkeyRoute.on_line(piece.line, row.along)
				var off: Vector3 = (me.global_position - MonkeyRoute.at(piece, here.at)) * Basis(Vector3.UP, piece.yaw + here.turn)
				if off.z > 0.0 and off.z < 1.7 and absf(off.y) < 1.0:
					_hop = true
					me.jump()
					me._move(Vector3.ZERO, delta)
					return
			continue
		if trap.has("stab"):
			continue
		var ahead := ((spot - me.global_position) * Vector3(1, 0, 1)).dot(way.normalized())
		if ahead > 0.4 and ahead < 2.4 and absf(spot.y - 5.0 - me.global_position.y) < 0.4:
			for t: float in [ahead / 6.5 - 0.12, ahead / 6.5, ahead / 6.5 + 0.12]:
				if absf(sin(MonkeyRoad.swings(trap, climb.clock + t)) * trap.long) < 1.75:
					go = false
	if from.plat.has("throws"):
		me._move((way * 1.6).limit_length(1.0), delta)
		return
	if to.plat.get("moves", "") == "leap" and go and not edge and MonkeyRoute.leap(to.plat, climb.clock) == (0.0 if to.plat.lift else 1.0):
		if from.plat.look == "koi" or MonkeyRoute.leap(to.plat, climb.clock - 0.9) < 1.0:  # at one that just came up
			me._move(way.normalized(), delta)
		else:
			me._move(Vector3.ZERO, delta)
		return
	if not go or not edge and to.plat.has("moves") and _off(from, me.global_position + way.normalized() * 0.75) > 0.0 and way.length() > 0.1 and not (gap < can * 0.8 and rise < 0.75 and rise > -1.6):
		me._move(Vector3.ZERO if edge or not from.plat.has("moves") else Vector3.ZERO, delta)
		return
	if edge and gap > 0.05 or (rise > 0.3 and gap < 0.7):
		me.jump()
	me._move(way.normalized(), delta)


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
