extends SceneTree
## godot --headless --path . -s tests/test_climb.gd
## The Monkey Road, alone: the gate, falling, yards, the bath, what lives there, the three bosses, starting over and the top.

var game: Game
var me: Player
var climb: Climb
var failed := false


func _initialize() -> void:
	create_timer(200.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7786
	root.add_child(game)
	await process_frame
	climb = game.climb

	# The gate at home
	me = game.local_player()
	me.global_position = LairGrounds.TORII + Vector3(-1.0, 0.1, 0.3)
	await _frames(20)
	_check("the red gate in the garden shows its tag", game.keeper.tag.visible)
	game.ask_garden("climb", 0)
	await _until(func() -> bool: return climb.on, 4.0)
	_check("and takes you to the Monkey Road", climb.on and not game.in_lair and game.crew == climb)
	me = game.local_player()
	_check("you start on its first deck, with three wands", me.global_position.distance_to(climb.road.legs[0].deck.middle) < 6.0 and game.stands.size() == 3 and game.stands[0].wand != "")
	await _until(func() -> bool: return game.round_active, 5.0)
	_check("of ten legs only the next one is there", climb.road.legs.size() == 10 and climb.place()._legs[1].is_inside_tree() and not climb.place()._legs[2].is_inside_tree())
	_check("you are the only one", game.players.size() == 1)

	# Falling
	await _frames(30)
	_check("you stand on something", me.is_on_floor())
	var spot := climb.foothold
	me.global_position += Vector3(30, 0, 0)
	await _until(func() -> bool: return me.health < 100.0, 4.0)
	_check("a fall costs ten (%.0f) and puts you back" % me.health, is_equal_approx(me.health, 90.0) and me.global_position.distance_to(spot) < 1.5)

	# A yard
	climb._lay(3, 0)  # neon first
	await _onto(1)
	await _until(func() -> bool: return not climb.pests().is_empty(), 2.0)
	var kinds := climb.pests().map(func(p: Pest) -> String: return p.kind)
	_check("somebody lives in the yard: %s" % [kinds], kinds.has("umbrella") and kinds.has("vendor"))
	_check("more for four mages", Climb.gang(0, true, 4).size() > Climb.gang(0, true, 1).size() and Climb.gang(2, true, 1).size() > Climb.gang(0, true, 1).size())
	_check("the road does not go on yet", climb.front == 1 and not climb.done.has(1))
	await _attacked("an umbrella", "umbrella", 2.6, 6.0)
	await _attacked("a vending machine", "vendor", 4.0, 7.0)
	var one: Pest = climb.pests()[0]
	var health := one.health
	game.server_shoot(1, "spark", one.chest_position() + Vector3(0, 0.2, 2.0), one.chest_position(), 0.5)
	await _until(func() -> bool: return game._projectiles.is_empty(), 2.0)
	_check("spells hurt them (%.0f of %.0f)" % [one.health if is_instance_valid(one) else 0.0, health], not is_instance_valid(one) or one.health < health)
	await _kill_all()
	await _until(func() -> bool: return climb.front == 2, 2.0)
	_check("when all are gone the road goes on", climb.front == 2 and climb.place()._legs[2].is_inside_tree())
	_check("and leaves something to pick up", game.items.spots[1].item != "")
	_check("but it is no camp", climb.camp == 0)

	# Shoved off
	climb._server_appear("umbrella", climb.road.legs[1].deck.middle, 1)
	await _frames(5)
	one = climb.pests()[0]
	one.global_position += Vector3(20, 0, 0)
	await _until(func() -> bool: return climb.pests().is_empty(), 3.0)
	_check("one that goes over the edge is gone", climb.pests().is_empty())

	# The bath
	me.health = 40.0
	var deck: Dictionary = climb.road.legs[2].deck
	await _onto(2)
	await _until(func() -> bool: return climb.camp == 2, 2.0)
	_check("the hot spring is a camp, and heals you", climb.camp == 2 and me.health == 100.0)
	_check("with monkeys (%d)" % _monkeys(climb.place()._legs[2]), _monkeys(climb.place()._legs[2]) >= 8)
	me.health = 40.0
	me.jump_to(MonkeyRoute.at(deck, deck.plats[0].at + MonkeyRoad.POOL + Vector3(0, 0.2, 0)))
	await create_timer(1.5).timeout
	_check("in the water you get better (%.0f), up to your middle (%.2f)" % [me.health, me.global_position.y - deck.middle.y], me.health > 48.0 and me.global_position.y < deck.middle.y - 0.6)
	me.set_physics_process(false)
	for i in 50:
		if i % 8 == 0 and me.is_on_floor():
			me.jump()
		me._move(Basis(Vector3.UP, deck.yaw) * Vector3(1.0 if i < 42 else 0.0, 0, 0), 1.0 / 60.0)
		await physics_frame
	me.set_physics_process(true)
	await _frames(70)
	_check("and you can climb out (%.2f)" % (me.global_position.y - deck.middle.y), me.is_on_floor() and me.global_position.y > deck.middle.y - 0.2)

	# The bosses
	for boss: String in Yokai.BOSSES_:
		await _boss(boss)

	# The whole party down
	climb._lay(3, 2)
	climb.camp = 2
	climb._start_over()
	game._begin_round()
	await _onto(3)
	await _until(func() -> bool: return climb.boss != null, 2.0)
	game._server_damage(me, 999.0)
	await _frames(3)
	_check("down, you float about as a soul", me.down and me.is_soul())
	await _until(func() -> bool: return not me.down, 5.0)
	_check("and wake at the last camp, with the boss gone", not me.down and me.health == 100.0 and me.global_position.distance_to(climb.road.legs[2].deck.middle) < 9.0 and climb.pests().filter(func(p: Pest) -> bool: return (p as Yokai).is_boss()).is_empty() and climb.front == 3)
	await _onto(3)
	await _until(func() -> bool: return climb.boss != null, 2.0)
	_check("it comes back when you do", climb.boss != null)
	await _kill_all()

	await _things_that_move()

	# The top
	var last := climb.road.legs.size() - 1
	climb._lay(3, last - 1)
	game._begin_round()
	await _onto(last)
	await _until(func() -> bool: return climb.boss != null, 2.0)
	_check("the fox or the skeleton waits at the top (%s)" % climb.boss.kind, climb.boss.kind in ["fox", "gasha"])
	var coins := game.profile.coins
	await _kill_all()
	await _until(func() -> bool: return game.match_over, 2.0)
	_check("beaten, the sun comes up and you are paid (%d)" % (game.profile.coins - coins), game.match_over and climb.place()._dawning and game.profile.coins - coins >= Climb.TOP_COINS)
	await _until(func() -> bool: return game._gates.size() == 2, 5.0)
	_check("two portals open", game._gates.size() == 2)
	var before := str(climb.road.legs)
	climb.begin_at("")
	game._request_rematch()
	await _until(func() -> bool: return game.round_active, 5.0)
	_check("once more is another road", str(climb.road.legs) != before and climb.front == 1 and not climb.place()._dawning)
	game.leave("")
	await _frames(10)
	_check("home again", game.in_lair and not climb.on)
	game._server_start_night()
	await _until(func() -> bool: return game.round_active, 5.0)
	_check("and the Night Shift still works", game.night.on and game.crew == game.night)
	quit(1 if failed else 0)


func _boss(kind: String) -> void:
	climb.begin_at(kind)
	climb.server_lay()
	game._begin_round()
	await _onto(climb.front)
	await _until(func() -> bool: return climb.boss != null, 2.0)
	_check("%s: waits on its deck" % kind, climb.boss != null and climb.boss.kind == kind)
	if climb.boss == null:
		return
	var it: Yokai = climb.boss
	var seen := {}
	var shots := {}
	var hurt := 0.0
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 20000:  # stay close for a while, then far away
		var near := Time.get_ticks_msec() - began < 9000
		me.health = 100.0
		var deck: Dictionary = climb.road.legs[climb.front].deck
		if kind == "gasha":  # that one does not come onto the deck: in the middle for a while, then at the rim
			var spot: Vector3 = deck.middle + (Vector3.ZERO if near else Vector3(0, 0, 7.5).rotated(Vector3.UP, deck.yaw))
			if not me.down and me.global_position.distance_to(spot) > 5.0:
				me.jump_to(spot + Vector3.UP * 0.05)
		elif not me.down and (me.global_position - it.global_position).length() < (0.0 if near else 6.0) or me.global_position.y < deck.middle.y - 1.0 or near and me.global_position.distance_to(it.global_position) > 3.0:
			var way: Vector3 = (deck.middle - it.global_position) * Vector3(1, 0, 1)
			way = way.normalized() if way.length() > 0.5 else Vector3.FORWARD
			me.jump_to(it.global_position * Vector3(1, 0, 1) + Vector3.UP * (deck.middle.y + 0.05) + way * (2.2 if near else 9.0))
		await physics_frame
		seen[it.state] = true
		hurt = maxf(hurt, 100.0 - me.health)
		for shot: Projectile in game._projectiles.values():
			shots[shot.spell] = true
		for mark: Dictionary in climb.marks._marks + climb.marks._wheels:
			shots[mark.get("kind", "wheel")] = true
	_check("%s: hits for up to %.0f, does %s and throws %s" % [kind, hurt, seen.keys(), shots.keys()], hurt > 5.0 and seen.size() >= 5 and not shots.is_empty())
	it.health = it.full * 0.4
	await create_timer(1.0).timeout
	if kind == "gasha":
		_check("gasha: stands beside its deck", (it.global_position - (it as Gasha).at(Gasha.STANDS)).length() < 0.1)
	else:
		_check("%s: stays on its deck" % kind, climb.place().is_on_deck(climb.front, it.global_position * Vector3(1, 0, 1) + Vector3.UP * climb.road.legs[climb.front].deck.middle.y))
	var leg := climb.front
	await _kill_all()
	await _until(func() -> bool: return climb.boss == null, 2.0)
	_check("%s: can be killed" % kind, climb.done.has(leg) and (kind in ["fox", "gasha"] or climb.camp == leg))
	game.match_over = false
	await _frames(3)


func _things_that_move() -> void:
	# Find a leg with each of these
	var want := {"folded umbrella": false, "drum": false, "leaf": false, "stripe": false, "trap": false, "raft": false, "chopsticks": false, "fox fire": false, "thousand gates": false, "gates on firm ground": false, "scaffold on a roof": false, "pool under the wind": false}
	for n in 20:
		climb._lay(20 + n, 0)
		game._begin_round()
		for leg in range(1, climb.road.legs.size()):
			climb.place().show_legs(leg, leg, false)
			await _frames(2)
			for k in climb.road.legs[leg].pieces.size():
				var piece: Dictionary = climb.road.legs[leg].pieces[k]
				if piece.kind == "ring" and not piece.traps.is_empty() and not want.chopsticks:
					var trap: Dictionary = piece.traps[0]
					var hits := 0
					var warned := true
					for i in 600:
						var now := MonkeyRoute.stab(trap, i / 60.0)
						if climb.place().struck(MonkeyRoute.at(piece, now.at + Vector3(0.2, 0.9, 0)), i / 60.0) != Vector3.ZERO:
							hits += 1
							warned = warned and MonkeyRoute.stab(trap, i / 60.0 - 0.6).sure > 0.0 and MonkeyRoute.stab(trap, i / 60.0 - 0.6).at.distance_to(now.at) < 0.6
					want.chopsticks = hits > 20 and hits < 200 and warned
				if piece.kind == "torii" and not want["fox fire"]:
					var fires: Dictionary = piece.traps[0]
					var mid := MonkeyRoute.on_line(piece.line, fires.long / 2.0)
					var standing := 0
					var jumping := 0
					for i in 1800:
						var here: Vector3 = MonkeyRoute.at(piece, mid.at)
						standing += 1 if climb.place().struck(here + Vector3.UP, i / 60.0) != Vector3.ZERO else 0
						jumping += 1 if climb.place().struck(here + Vector3.UP * 1.8, i / 60.0) != Vector3.ZERO else 0
					want["fox fire"] = standing > 20 and standing < 300 and jumping == 0
					var gates := 0
					for row: MultiMeshInstance3D in climb.place()._legs[leg].get_child(k).find_children("*", "MultiMeshInstance3D", true, false):
						gates += row.multimesh.instance_count
					want["thousand gates"] = gates == 1000
					var firm := 0  # between the posts, wherever there is a path
					var asked := 0
					for i in range(0, piece.line.size(), 2):
						for side: float in [-1.0, 1.0]:
							var between := MonkeyRoute.on_line(piece.line, (piece.line[i].along + piece.line[i + 1].along) / 2.0)
							var spot := MonkeyRoute.at(piece, between.at + Basis(Vector3.UP, between.turn) * Vector3(2.0 * side, 0, 0))
							var under := me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.5, spot + Vector3.DOWN * 0.3))
							asked += 1
							firm += 1 if under and absf(under.position.y - spot.y) < 0.05 else 0
					want["gates on firm ground"] = firm == asked and asked > 8
				if piece.kind == "updraft" and piece.mood != "reeds" and not want["pool under the wind"]:
					var wind: Dictionary = piece.winds[1]  # let go of just as it stops: into the water, and up again with the next one
					var wet := false
					for i in 1200:
						if MonkeyRoute.blows(wind, climb.clock) == 0.0:
							break
						await physics_frame
					climb.foothold = MonkeyRoute.at(piece, piece.plats[0].at)
					climb.shut = 0.0
					me.health = 100.0
					var surface := MonkeyRoute.at(piece, wind.at + Vector3.DOWN * (wind.tall + RoadRides.UNDER)).y
					me.jump_to(MonkeyRoute.at(piece, Vector3(wind.at.x, wind.at.y - wind.tall - 1.0, wind.at.z)))
					for i in 900:
						await physics_frame
						wet = wet or me.is_on_floor() and me.global_position.y < surface - 0.3
						if wet and me.global_position.y > surface + 6.0:
							want["pool under the wind"] = me.health == 100.0
							break
				if piece.kind == "scaffold" and not want["scaffold on a roof"]:
					var roof := climb.place().ground.roof_at(piece, -5.0)
					climb.foothold = MonkeyRoute.at(piece, piece.plats[0].at + Vector3.UP * 0.05)
					me.health = 100.0
					me.jump_to(MonkeyRoute.at(piece, Vector3(2.9, roof + 1.5, -5.0)))
					for i in 90:
						await physics_frame
						if me.global_position.distance_to(climb.foothold) < 1.5:
							want["scaffold on a roof"] = me.health < 100.0  # caught, and put back
							break
				if piece.kind == "updraft" and not piece.traps.is_empty() and not want["folded umbrella"]:
					var it: Dictionary = piece.traps[0].flyers[0]
					climb.foothold = MonkeyRoute.at(piece, it.at)
					climb.shut = 0.0
					climb._hit_until = 0.0
					me.armor_time = 0.0
					me.health = 100.0
					me.jump_to(MonkeyRoute.at(piece, MonkeyRoute.flyer(it, climb.clock) + Vector3.DOWN))
					climb._floats = true
					var fell := 0.0
					for i in 25:
						await physics_frame
						if climb.shut > 0.0:
							fell = minf(fell, me.velocity.y)
					want["folded umbrella"] = fell < -MonkeyRoute.DRIFT - 0.5
				if piece.kind == "beam" and not want.trap:
					var hit := 0
					for i in 240:
						if climb.place().struck(MonkeyRoute.at(piece, piece.traps[0].at + Vector3.DOWN * 4.0), i / 60.0) != Vector3.ZERO:
							hit += 1
					want.trap = hit > 20 and hit < 160
				var plat: Dictionary = piece.plats[0]
				if not want.has(plat.look) or want[plat.look]:
					continue
				me.health = 100.0
				climb.foothold = MonkeyRoute.at(piece, plat.at)
				var body: Node3D = climb.place()._legs[leg].get_child(k).get_child(0)
				match plat.look:
					"drum":
						me.jump_to(MonkeyRoute.at(piece, plat.at + Vector3.UP * 0.3))
						var top := 0.0
						for i in 90:
							await physics_frame
							top = maxf(top, me.global_position.y - body.global_position.y)
						want.drum = top > plat.throws * plat.throws / 32.0 * 0.8
					"raft":
						for i in 200:  # the clock must have moved it
							await physics_frame
							if i == 1:
								me.jump_to(body.global_position + Vector3.UP * 0.1)
						want.raft = me.global_position.distance_to(body.global_position) < 1.0
					"leaf":
						me.jump_to(MonkeyRoute.at(piece, plat.at + Vector3.UP * 0.1))
						await create_timer(0.6).timeout
						var held := absf(me.global_position.y - body.global_position.y) < 0.2
						await create_timer(1.1).timeout
						want.leaf = held and me.global_position.y < MonkeyRoute.at(piece, plat.at).y - 1.0
					"stripe":
						var gone := 0
						for i in 440:
							await physics_frame
							gone += 1 if climb.place()._moving[leg][0].solid.disabled else 0
						want.stripe = gone > 100 and gone < 200
		if not want.values().has(false):
			break
	for what: String in want:
		_check("the %s does its thing" % what, want[what])


## Puts me on the deck of a leg, and its leg there if it is not yet.
func _onto(leg: int) -> void:
	climb.front = leg
	climb.done.erase(leg)
	climb._wakened.erase(leg)
	for i in leg:
		climb.done[i] = true
	climb.place().show_legs(maxi(0, leg - 1), leg, false)
	climb.foothold = climb.place().spot_on(leg, 0)
	me.jump_to(climb.place().spot_on(leg, 0) + Vector3.UP * 0.1)
	await _frames(12)


func _attacked(what: String, kind: String, away: float, within: float) -> void:
	var it: Pest
	for p: Pest in climb.pests():
		if p.kind == kind:
			it = p
	me.health = 100.0
	var least := 100.0
	var began := Time.get_ticks_msec()
	while least >= 100.0 and Time.get_ticks_msec() - began < within * 1000.0 and is_instance_valid(it):
		var way: Vector3 = ((climb.road.legs[climb.front].deck.middle - it.global_position) * Vector3(1, 0, 1)).normalized()
		if me.global_position.distance_to(it.global_position) > away + 3.0:
			me.jump_to(it.global_position + way * away + Vector3.UP * 0.1)
		await physics_frame
		least = minf(least, me.health)
	_check("%s hurts you (%.0f)" % [what, 100.0 - least], least < 100.0 and least > 60.0)


func _kill_all() -> void:
	for i in 40:
		if climb.pests().is_empty():
			return
		for p: Pest in climb.pests():
			climb.server_hurt(p, 9999.0, false, me, true)
		await _frames(3)


func _monkeys(root_: Node) -> int:
	var count := 0
	for node in root_.find_children("*", "Node3D", true, false):
		if node is SnowMonkey and node.is_visible_in_tree():
			count += 1
	return count


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
