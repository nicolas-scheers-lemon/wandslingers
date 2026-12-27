extends SceneTree
## godot --headless --path . -s tests/test_climb_run.gd -- <first seed> <how many>
## Somebody without any magic runs the whole Monkey Road, with nothing but legs. Yards and bosses are waved through.

var game: Game
var me: Player
var climb: Climb
var failed := false
var falls := {}
var hits := 0


func _initialize() -> void:
	create_timer(1200.0).timeout.connect(quit.bind(2))
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 1
	var many := int(args[1]) if args.size() > 1 else 2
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
	var tumbles := 0
	var began := climb.clock
	var since := 0.0  # any progress
	var delta := 1.0 / 60.0
	var was_at := me.global_position
	while here < stops.size() - 1 and tumbles < 60 and since < 40.0:
		await physics_frame
		since += delta
		me.health = 100.0
		for pest: Pest in climb.pests():
			climb.server_hurt(pest, 9999.0, false, null, true)
		if me.global_position.distance_to(was_at) > 4.0:  # caught, and put back
			tumbles += 1
			var kind: String = stops[here + 1].piece.kind + ("*" if stops[here + 1].piece.neon else "")
			falls[kind] = falls.get(kind, 0) + 1
			var least := INF
			for i in range(0, here + 1):
				var spot: Vector3 = MonkeyRoute.at(stops[i].piece, stops[i].plat.at)
				if not stops[i].plat.has("moves") and _off(stops[i], climb.foothold) < 0.2 and absf(spot.y - climb.foothold.y) < 0.5 and climb.foothold.distance_to(spot) < least:
					least = climb.foothold.distance_to(spot)
					here = i
			since = 0.0
		was_at = me.global_position
		if me.is_on_floor():
			for i in range(mini(stops.size() - 1, here + (16 if stops[here + 1].plat.has("hub") else 7)), here, -1):
				if stops[i].body.is_inside_tree() and _off(stops[i], me.global_position) < 0.1 and absf(me.global_position.y - stops[i].body.global_position.y) < 0.25:
					here = i
					since = 0.0
					break
			var deck: Dictionary = climb.road.legs[climb.front].deck
			if stops[here].leg == climb.front and stops[here].plat.look == deck.kind and not climb.done.has(climb.front):
				climb._server_done()
				for i in 130:  # the road needs a moment to come up
					await physics_frame
					me._move(Vector3.ZERO, delta)
				was_at = me.global_position
		if here == stops.size() - 1:
			break
		var next: Dictionary = stops[here + 1]
		if next.plat.get("moves", "") in ["round", "over"] or stops[here].plat.get("moves", "") in ["round", "over"]:
			next = _wheel(stops, here)
		_steer(stops[here], next, delta)
		was_at = me.global_position
	var there := here == stops.size() - 1
	_check("road %d is done on foot in %.0f s, with %d falls and %d knocks%s" % [seed_, climb.clock - began, tumbles, hits, "" if there else " NOT: stuck before %s %s, leg %d" % [stops[here + 1].piece.kind, "neon" if stops[here + 1].piece.neon else "old", stops[here + 1].leg]], there and tumbles <= 12)
	if not there:
		var next: Dictionary = stops[here + 1]
		print("  at ", me.global_position, " floor ", me.is_on_floor(), " standing on ", stops[here].plat.look, " ", stops[here].body.global_position if stops[here].body.is_inside_tree() else "gone",
			", next ", next.plat.look, " ", next.body.global_position if next.body.is_inside_tree() else "gone", " off ", _off(next, me.global_position) if next.body.is_inside_tree() else 0.0, " front ", climb.front, " done ", climb.done.keys())
	hits = 0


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


func _off(stop: Dictionary, at: Vector3) -> float:
	var local: Vector3 = (at - stop.body.global_position) * Basis(Vector3.UP, stop.body.global_rotation.y)
	return MonkeyRoute.outside(stop.plat, local)


func _steer(from: Dictionary, to: Dictionary, delta: float) -> void:
	if not to.body.is_inside_tree():
		me._move(Vector3.ZERO, delta)
		return
	var goal: Vector3 = to.body.global_position
	var deck: bool = to.plat.size.x > 9.0
	if deck or to.plat.look == "plank":  # just the edge of it
		goal = MonkeyRoute.at(to.piece, to.plat.at + Vector3(0, 0, to.plat.size.y / 2.0 - 1.0))
	if from.plat.look == "spring":  # not through the bath
		var local: Vector3 = (me.global_position - from.body.global_position) * Basis(Vector3.UP, from.body.global_rotation.y)
		if local.z > -4.6:
			goal = from.body.global_transform * Vector3(1.9, 0, 1.6 if local.x < 1.2 and local.z > 1.7 else -5.0)
	var way := (goal - me.global_position) * Vector3(1, 0, 1)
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
		var spot: Vector3 = MonkeyRoute.at(to.piece if trap in to.piece.traps else from.piece, trap.at)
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
	if not go or not edge and to.plat.has("moves") and _off(from, me.global_position + way.normalized() * 0.75) > 0.0 and way.length() > 0.1 and not (gap < can * 0.8 and rise < 0.75 and rise > -1.6):
		me._move(Vector3.ZERO if edge or not from.plat.has("moves") else Vector3.ZERO, delta)
		return
	if edge and gap > 0.05 or (rise > 0.3 and gap < 0.7):
		me.jump()
	me._move(way.normalized(), delta)


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
