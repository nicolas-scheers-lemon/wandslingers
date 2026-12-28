class_name Climb
extends NightShift
## The Monkey Road: one to four mages climb a road that is different every time, half old Japan and half Shibuya. Yards
## have to be cleared before the road goes on, every stage ends with a boss, and snow monkeys in a hot spring keep your
## place. What the road is made of is in monkey_route.gd, what it looks like in monkey_road.gd, what lives there in yokai.gd.
## Falling friends, spells that mix and who is hit work as in the Night Shift, which this borrows them from.

const TUMBLE := 10.0  # what a fall costs you
const DEEP := 9.0  # how far below your last foothold you are caught
const LAG := 10.0  # seconds before the monkeys fetch whoever is still on the way
const RETRY := 3.0
const TOP_COINS := 60
const WARM := 14.0  # health a second in the hot water
const TETHER := 3.0  # how far a ghost gets from its friend

var road: MonkeyRoute
var clock := 0.0  # what everything that moves goes by; the host's, on every machine
var camp := 0  # the leg whose deck you start again from
var front := 0  # the last leg that is there
var done := {}  # leg -> its deck has nothing left to give
var foothold := Vector3.ZERO  # where the player at this machine last stood on something that stays

var _seed := 0
var _began := 0  # the leg this road began on
var _start_leg := 0
var _start_boss := ""
var _wakened := {}  # server only: leg -> what lived there has come out
var _late := {}  # server only: leg -> when the last ones are fetched
var _again := 0.0
var _soak := 0.0  # seconds you have been in the bath
var marks := FloorMarks.new()  # what the bosses draw on the floor
var _rings: Array[Dictionary] = []  # server only: shocks running over the ground
var _tumbled_at := {}
var _next_tick := 0.0
var _next_mood := 0.0
var _hit_until := 0.0
var _toss := 0.0
var _floats := false
var _wet := false  # in the pool under a hot wind
var shut := 0.0  # how long your umbrella stays folded


func _ready() -> void:
	marks.game = game
	marks.name = "Marks"
	add_child(marks)


func _here() -> bool:
	return game._arena_shown == Game.CLIMB


func place() -> MonkeyRoad:
	return game.arena as MonkeyRoad


## --climb=2 begins at the second stage, --climb=oni (or any boss) right in front of that boss, --climb=torii
## (or any other of MonkeyRoute.HURDLES) in front of that hurdle.
func begin_at(what: String) -> void:
	_start_boss = what if what in Yokai.BOSSES_ + MonkeyRoute.HURDLES else ""
	_start_leg = (clampi(int(what), 1, MonkeyRoute.STAGES) - 1) * MonkeyRoute.LEGS


## The boss at the end of this leg.
func boss_of(leg: int) -> String:
	return road.bosses.get(leg, "")


# --- A new road ---

func server_lay() -> void:
	var seed_ := randi() % 1000000
	var from := _start_leg
	if _start_boss != "":  # a road that has this one on it
		for i in 60:
			road = MonkeyRoute.make(seed_ + i)
			var there := range(1, road.legs.size()).filter(func(l: int) -> bool: return road.legs[l].pieces[0].kind == _start_boss or road.legs[l].deck.kind == "boss" and boss_of(l) == _start_boss)
			if not there.is_empty():
				seed_ += i
				from = there[0] - 1
				break
	_lay.rpc(seed_, from)


@rpc("authority", "call_local", "reliable")
func _lay(seed_: int, from: int) -> void:
	road = MonkeyRoute.make(seed_)
	_seed = seed_
	_began = from
	camp = from
	clock = 0.0
	place().build(road, game)
	place().start_from(camp)
	game.items.clear()
	for leg in road.legs:
		game.items._add_spot(leg.deck.middle)
	game._place_stands(place().stands)
	_start_over()


## Everything back to how it was at the last camp.
func _start_over() -> void:
	done.clear()
	_wakened.clear()
	_late.clear()
	_rings.clear()
	marks.clear()
	_tumbled_at.clear()
	_again = 0.0
	if on and place().road == null:  # we have been here before, and that was another road
		road = null
	if road == null or not on:
		return
	front = mini(camp + 1, road.legs.size() - 1)
	for i in camp + 1:
		done[i] = true
	place().show_legs(camp, front, false)
	foothold = place().spot_on(camp, 0)


# --- A friend who comes in while we climb ---

func welcomes() -> bool:
	return on and game.round_active and road != null and boss == null and _again <= 0.0


func picture() -> Dictionary:
	return {"seed": _seed, "began": _began, "camp": camp, "front": front, "clock": clock, "done": done, "from": place()._from, "pests": pests().map(_describe)}


func _describe(p: Pest) -> Dictionary:
	return super(p).merged({"leg": (p as Yokai).deck, "roam": (p as Yokai).roam})


func adopt(seen: Dictionary) -> void:
	_lay(seen.seed, seen.began)
	for leg in range(_began + 1, seen.camp + 1):
		if road.legs[leg].deck.kind != "yard":
			place().make_camp(leg)
	camp = seen.camp
	front = seen.front
	clock = seen.clock
	done = seen.done
	place().show_legs(seen.from, front, false)
	foothold = place().spot_on(camp, 0)
	_arriving = true
	for one: Dictionary in seen.pests:
		_appear(one.id, one.kind, one.where, one.luck, one.tough, one.leg, one.roam)
		_catch_up(one)
	_arriving = false


## At the last hot spring. If the others are far ahead, the monkeys bring you along at the next one.
func threshold(i: int) -> Vector3:
	return place().spot_on(camp, i)


# --- Every frame ---

func _physics_process(delta: float) -> void:
	if not on or road == null:
		return
	clock += delta
	place().move(clock, delta)
	_mind_your_step(delta)
	_feel(delta)
	if not multiplayer.is_server():
		return
	_next_tick -= delta
	if _next_tick <= 0.0:
		_next_tick = 0.5
		for id: int in game.listeners():
			_tick.rpc_id(id, clock)
	if not game.round_active:
		return
	_tell_where()
	_run_rings(delta)
	if _again > 0.0:
		_again -= delta
		if _again <= 0.0:
			_server_again()
			return
	_watch_the_deck(delta)
	for p: Player in mages():
		if not p.down and place().in_the_bath(p.global_position):
			p.health = minf(100.0, p.health + WARM * delta)


@rpc("authority", "call_remote", "unreliable")
func _tick(host_clock: float) -> void:
	clock = host_clock if absf(host_clock - clock) > 0.3 else lerpf(clock, host_clock, 0.15)


## What the player at this machine stands on, and what happens if that is nothing.
func _mind_your_step(delta: float) -> void:
	var me := game.local_player()
	if me == null:
		return
	_hit_until -= delta
	if place().in_the_bath(me.global_position):
		_soak += delta
		if _soak > 3.0 and _soak - delta <= 3.0:
			game.did("bath")
	_toss -= delta
	var lost := false  # down on a roof you cannot get up from
	if me.is_on_floor():
		var ground := me._ray_down(0.3, 0.7)
		if ground:
			lost = ground.collider.has_meta("lost")
			if ground.collider.has_meta("safe"):
				foothold = ground.collider.get_meta("safe")
			elif ground.collider.has_meta("throws") and _toss <= 0.0 and not me.down:
				_toss = 0.25
				me.velocity.y = ground.collider.get_meta("throws")
				_drummed.rpc(ground.collider.global_position)
			me.ride = ground.collider.get_meta("ride", -1)
			if ground.collider.has_meta("pool"):
				if not _wet and me.global_position.y < ground.collider.global_position.y - 0.1:
					_wet = true
					_splashed.rpc(Vector3(me.global_position.x, ground.collider.global_position.y, me.global_position.z))
			else:
				_wet = false
	elif _wet and place().lifts(me.global_position, clock):
		_wet = false
	me.carry = place().ride_speed(me.ride, clock) if me.ride >= 0 else Vector3.ZERO
	_float_along(me, delta)
	if (me.global_position.y < foothold.y - DEEP or lost) and not me.down:
		var spot := foothold + Vector3.UP * 0.1
		me.jump_to(spot)
		_fell_off.rpc_id(1, spot)
	if _hit_until <= 0.0 and not me.down and me.armor_time <= 0.0:
		var force := place().struck(me.chest_position(), clock)
		if force != Vector3.ZERO:
			_hit_until = 0.7
			me.push(force)
			if _floats:
				shut = 0.5
			_knocked.rpc(me.chest_position())


## Hot air takes you up, and as long as you have not landed your umbrella brings you down gently.
func _float_along(me: Player, delta: float) -> void:
	if me.down:
		return
	shut = maxf(0.0, shut - delta)
	if shut > 0.0:  # something flew into your umbrella
		return
	if place().lifts(me.global_position, clock):
		if not _floats:
			game.sounds.play_at("flap", me.chest_position(), -4.0)
		_floats = true
		me.velocity.y = move_toward(me.velocity.y, 6.5, 48.0 * delta)
	elif me.is_on_floor() or not place().in_the_draught(me.global_position):
		_floats = false
	elif _floats:
		me.velocity.y = move_toward(me.velocity.y, -MonkeyRoute.DRIFT, 40.0 * delta) if me.velocity.y < -MonkeyRoute.DRIFT else me.velocity.y


@rpc("any_peer", "call_local", "unreliable")
func _drummed(where: Vector3) -> void:
	if on:
		game.sounds.play_at("taiko", where)
		place().thump(where)
		Effects.shockwave(game.effects, where + Vector3.UP * 0.1, Color(1.0, 0.75, 0.4), 1.6)


@rpc("any_peer", "call_local", "unreliable")
func _splashed(where: Vector3) -> void:
	if on:
		game.sounds.play_at("splash", where, -3.0)
		Effects.burst(game.effects, where + Vector3.UP * 0.2, Color(0.7, 0.95, 1.0), 0.8)


@rpc("any_peer", "call_local", "unreliable")
func _knocked(where: Vector3) -> void:
	if on:
		game.sounds.play_at("slap", where, 2.0)
		Effects.burst(game.effects, where, Color(1.0, 0.85, 0.6), 0.6)


@rpc("any_peer", "call_local", "reliable")
func _fell_off(spot: Vector3) -> void:
	var p: Player = game.players.get(game._sender())
	var now := Time.get_ticks_msec() / 1000.0
	if not multiplayer.is_server() or p == null or p is Pest or p.down or not game.round_active or now - _tumbled_at.get(p.peer_id, -9.0) < 0.4:
		return
	_tumbled_at[p.peer_id] = now
	_put_back.rpc(spot)
	game._server_damage(p, TUMBLE)


@rpc("authority", "call_local", "reliable")
func _put_back(spot: Vector3) -> void:
	SpellLooks.impact(game.effects, spot + Vector3.UP, "blink", 0.8)
	game.sounds.play_at("blink", spot + Vector3.UP, -4.0)


## The light and the music go along with the part of the road you are on.
func _feel(delta: float) -> void:
	_next_mood -= delta
	var me := game.local_player()
	if me == null or _next_mood > 0.0:
		return
	_next_mood = 0.4
	var neon := place().neon_at(me.global_position)
	place().neon = neon
	game.sounds.cross_to("neon" if neon else "shrine")


## A ghost floats after the friend who could bring it back.
func drift(p: Player, direction: Vector3, delta: float) -> void:
	var friend: Player = null
	for other: Player in mages():
		if not other.down and (friend == null or other.global_position.distance_to(p.global_position) < friend.global_position.distance_to(p.global_position)):
			friend = other
	var goal := p.global_position + direction * 4.5 * delta
	p.velocity = Vector3.ZERO
	if friend:
		var gap := goal - friend.global_position
		var flat := (gap * Vector3(1, 0, 1)).limit_length(TETHER)
		var pull := friend.global_position + flat
		goal = goal.lerp(Vector3(pull.x, friend.global_position.y, pull.z), minf(1.0, delta * 4.0))
	p.global_position = goal


# --- Decks (server only) ---

func _watch_the_deck(_delta: float) -> void:
	var deck: Dictionary = road.legs[front].deck
	if not done.has(front):
		var here := mages().filter(func(p: Player) -> bool: return not p.down and place().is_on_deck(front, p.global_position))
		if not _wakened.has(front):
			if not here.is_empty() and not (deck.kind == "boss" and game.expects_somebody()):
				_wakened[front] = true
				match deck.kind:
					"spring": _server_done()
					"yard": _server_wake(deck)
					"boss": _server_wake(deck)
		elif not pests().any(func(p: Pest) -> bool: return (p as Yokai).deck == front):
			_server_done()
			return
	for leg: int in _late.keys():
		if clock > _late[leg]:
			_late.erase(leg)
			var i := 0
			for p: Player in mages():
				i += 1
				var gap: Vector3 = p.global_position - road.legs[leg].deck.middle
				if not p.down and gap.z > road.legs[leg].deck.plats[0].size.x * 0.5 + 3.0:  # the road always runs north
					_fetch.rpc(p.peer_id, place().spot_on(leg, i))
			_hide_behind.rpc(leg)


## Who waits for you in a yard.
static func gang(stage: int, neon: bool, mages_: int) -> Array[String]:
	var out: Array[String] = []
	for i in 2 + stage + mages_ / 2:
		out.append("umbrella")
	for i in 1 + (stage + mages_) / 2:
		out.append("vendor" if neon else "lantern")
	if stage > 0:
		out.append("lantern")
	return out


func _server_wake(deck: Dictionary) -> void:
	var leg := front
	if deck.kind == "boss":
		var who := boss_of(leg)
		_server_appear(who, MonkeyRoute.at(deck, deck.plats[0].at + (Gasha.STANDS if who == "gasha" else Vector3(0, 0, -5.0))), leg)
		return
	var gang_ := gang(road.legs[leg].stage, deck.neon, mages().size())
	for i in gang_.size():
		var turn := TAU * (i + 0.5) / gang_.size()
		var far: float = deck.plats[0].size.x * (0.4 if gang_[i] == "vendor" else 0.3)
		_server_appear(gang_[i], MonkeyRoute.at(deck, deck.plats[0].at + Vector3(sin(turn), 0, cos(turn)) * far), leg)


func _server_appear(kind: String, where: Vector3, leg: int, roam := 0.0) -> void:
	_next_id += 1
	var tough := 1.0 + 0.65 * (mages().size() - 1) if kind in Yokai.BOSSES_ else 1.0
	_appear.rpc(_next_id, kind, where, randi() % 100000, tough, leg, roam if roam else road.legs[leg].deck.plats[0].size.x / 2.0 - 0.9)


## Something to shoot at you while you jump.
func _server_guard(leg: int) -> void:
	for piece: Dictionary in road.legs[leg].pieces:
		if piece.guard:
			var plat: Dictionary = piece.plats[piece.plats.size() / 2]
			var over := MonkeyRoute.at(piece, piece.hub + Vector3.UP * piece.tall * 0.6 if piece.has("hub") else plat.at)
			_server_appear("lantern", over, -1, 6.5 if piece.has("hub") else 4.0)


func _server_done() -> void:
	var leg := front
	var kind: String = road.legs[leg].deck.kind
	if leg == road.legs.size() - 1:
		_summit.rpc()
		return
	if kind != "yard":
		for p: Player in mages():
			if p.down:
				_server_raise(p.peer_id, 100.0)
			p.health = 100.0
		if mages().size() > 1:
			_late[leg] = clock + LAG
	for p: Pest in pests():  # nobody shoots at your back
		if (p as Yokai).deck < 0 and p.global_position.z > road.legs[leg].deck.middle.z:
			server_hurt(p, 999.0, false, null, true)
	_go_on.rpc(leg)
	_server_guard(leg + 1)
	if kind != "spring":
		var item: String = ["moonwater", "bomb", "boots", "potion", "bomb", "moonwater"].pick_random()
		game.items._put_out.rpc(leg, item, Items.uses(item))


## The whole party is down: once more from the last camp.
func _server_again() -> void:
	if not mages().all(func(p: Player) -> bool: return p.down):
		return
	_from_camp.rpc()
	for p: Player in mages():
		_server_raise(p.peer_id, 100.0)
	_server_guard(front)


func server_count() -> void:
	for p: Player in mages():
		if p.down and not souls.has(p.peer_id):
			_haunt.rpc(p.peer_id, Cauldron.RUNES.pick_random())
	if _again <= 0.0 and mages().all(func(p: Player) -> bool: return p.down):
		_again = RETRY


## Shoved off the edge. That counts.
func server_lost(pest: Pest) -> void:
	server_hurt(pest, 9999.0, false, null, true)


## A shock that runs over the ground: jump.
func server_ring(centre: Vector3, reach: float, damage: float, lasts: float, color := Color(1.0, 0.6, 0.25)) -> void:
	_rings.append({"at": centre, "reach": reach, "damage": damage, "lasts": lasts, "age": 0.0, "had": {}})
	_show_ring.rpc(centre, reach, lasts, color)


func _run_rings(delta: float) -> void:
	for ring: Dictionary in _rings.duplicate():
		ring.age += delta
		if ring.age > ring.lasts:
			_rings.erase(ring)
			continue
		var far: float = 0.8 + (ring.reach - 0.8) * ring.age / ring.lasts
		for p in game.foes_of(0):
			var gap: Vector3 = p.global_position - ring.at
			var flat := gap * Vector3(1, 0, 1)
			if ring.had.has(p.peer_id) or absf(flat.length() - far) > 0.55 or absf(gap.y) > 1.0 or p.is_airborne():
				continue
			ring.had[p.peer_id] = true
			if p.armor_time <= 0.0:
				game._push.rpc(p.peer_id, flat.normalized() * 6.0 + Vector3.UP * 4.0)
			game._server_damage(p, ring.damage)


# --- What everyone sees and hears ---

@rpc("authority", "call_local", "reliable")
func _appear(id: int, kind: String, where: Vector3, luck: int, tough: float, leg: int, roam: float) -> void:
	var p := Yokai.appear(game, id, kind, luck)
	p.full *= tough
	p.health = p.full
	p.position = where
	p.home = where if leg < 0 else road.legs[leg].deck.middle
	p.roam = roam
	p.deck = leg
	p.rotation.y = road.legs[maxi(leg, 0)].deck.yaw + PI
	game.players[id] = p
	game.get_node("Players").add_child(p)
	if _arriving:
		return
	if kind != "vendor":  # that one was there all along
		SpellLooks.impact(game.effects, where + Vector3.UP, "cloak", 1.0)
	match kind:
		"oni", "cat", "fox", "daruma", "gasha":
			boss = p
			Effects.shockwave(game.effects, where, Yokai.GLOW[kind], 7.0)
			game.sounds.play_at({"oni": "oni", "cat": "meow", "fox": "yip", "daruma": "tumble", "gasha": "groan"}[kind], where + Vector3.UP * 2.0, 5.0)
			game.sounds.play("gong", -4.0)
		"umbrella": game.sounds.play_at("flap", where, -3.0)
		"lantern": game.sounds.play_at("cackle", where, -8.0)


@rpc("authority", "call_local", "reliable")
func _act(id: int, what: String) -> void:
	var p := game.players.get(id) as Yokai
	if p == null:
		return
	p.act(what)
	var says := p.says(what)
	if says != "":
		game.sounds.play_at(says, p.chest_position(), 2.0 if p == boss else -4.0)


func _come_apart(p: Pest, heart: Vector3) -> void:
	marks.clear(p.peer_id)
	var glow: Color = Yokai.GLOW[p.kind]
	match p.kind:
		"umbrella":
			SpellLooks._once(game.effects, heart, SpellLooks._spray(SpellLooks._petal(), [Color(0.75, 0.2, 0.3), Color(0.35, 0.1, 0.3)], 26, 1.2, 0.14, 1.5, 4.0, Vector3(0, -4, 0)))
			game.sounds.play_at("flap", heart, 2.0)
		"lantern":
			SpellLooks._explode(game.effects, heart, 1.0)
			game.sounds.play_at("hit_spark", heart)
		"vendor":
			SpellLooks._crumble(game.effects, heart, 1.0)
			Effects.sparks(game.effects, heart, glow, Color(1.0, 0.9, 0.6), 14)
			game.sounds.play_at("smash", heart, 2.0)
		_:
			Effects.burst(game.effects, heart, glow, 2.8)
			Effects.shockwave(game.effects, p.global_position, glow, 8.0)
			SpellLooks._crumble(game.effects, heart, 1.6)
			game.sounds.play_at("boom", heart, 3.0)
			boss = null
			if p is Gasha:  # that takes a while to fall
				p.look.reparent(game.effects)
				(p.look as GashaLook).fall()
				game.sounds.play_at("groan", heart, 6.0)
				game.sounds.play_at("rattle", heart, 4.0)


func server_struck_part(p: Gasha, part: int, left: float) -> void:
	_struck_part.rpc(p.peer_id, part, left)


@rpc("authority", "call_local", "reliable")
func _struck_part(id: int, part: int, left: float) -> void:
	var p := game.players.get(id) as Gasha
	if p:
		p.struck_part(part, left)


## Teeth in the floor.
@rpc("authority", "call_local", "reliable")
func crunch(where: Vector3) -> void:
	SpellLooks._crumble(game.effects, where + Vector3.UP * 0.4, 2.0)
	game.sounds.play_at("boom", where, 3.0)
	game.sounds.play_at("clunk", where, 3.0)


func server_hand(p: Gasha, which: int, what: String, spot: Vector3, lasts: float) -> void:
	_hand.rpc(p.peer_id, which, what, spot, lasts)


@rpc("authority", "call_local", "reliable")
func _hand(id: int, which: int, what: String, spot: Vector3, lasts: float) -> void:
	var p := game.players.get(id) as Gasha
	if p:
		p.hand(which, what, spot, lasts)


@rpc("authority", "call_local", "reliable")
func _show_ring(centre: Vector3, reach: float, lasts: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.9
	mesh.outer_radius = 1.0
	mesh.rings = 40
	mesh.ring_segments = 6
	ring.mesh = mesh
	var ink := Effects.glow(color, 0.9)
	ring.material_override = ink
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(ring)
	ring.global_position = centre + Vector3.UP * 0.15
	ring.scale = Vector3(0.8, 4.0, 0.8)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(reach, 4.0, reach), lasts)
	tween.tween_property(ink, "albedo_color:a", 0.0, 0.15)
	tween.tween_callback(ring.queue_free)
	SpellLooks.erupt(game.effects, centre, 1.4)
	game.sounds.play_at("quake", centre, 0.0)


## Where a cat of two tonnes is about to come down.
@rpc("authority", "call_local", "reliable")
func show_shadow(where: Vector3, size: float, lasts: float) -> void:
	var spot := MeshInstance3D.new()
	spot.mesh = SpellLooks._ball(1.0, 18, 6)
	spot.material_override = Effects.glow(Color(0.1, 0.0, 0.02), 0.75)
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(spot)
	spot.global_position = where + Vector3.UP * 0.05
	spot.scale = Vector3(0.3, 0.02, 0.3)
	var tween := spot.create_tween()
	tween.tween_property(spot, "scale", Vector3(size, 0.02, size), lasts)
	tween.tween_callback(spot.queue_free)


@rpc("authority", "call_local", "reliable")
func puff(where: Vector3) -> void:
	SpellLooks.impact(game.effects, where, "soul_drain", 1.3)
	game.sounds.play_at("yip", where, 0.0)


## The deck has given what it had, and the road goes on.
@rpc("authority", "call_local", "reliable")
func _go_on(leg: int) -> void:
	done[leg] = true
	var kind: String = road.legs[leg].deck.kind
	var middle: Vector3 = road.legs[leg].deck.middle
	front = leg + 1
	if kind != "yard":
		camp = leg
		place().make_camp(leg)
		Effects.burst(game.effects, middle + Vector3.UP * 1.5, Color(0.8, 0.95, 1.0), 2.0)
		game.sounds.play_at("coo", middle + Vector3.UP, 3.0)
		game.sounds.play_at("splash", middle + Vector3.UP)
	else:
		Effects.shockwave(game.effects, middle, Color(1.0, 0.8, 0.4), 8.0)
	game.sounds.play("chime", -3.0)
	place().show_legs(maxi(0, leg - 2), front, true)


@rpc("authority", "call_local", "reliable")
func _hide_behind(leg: int) -> void:
	place().show_legs(leg, front, false)


@rpc("authority", "call_local", "reliable")
func _fetch(id: int, spot: Vector3) -> void:
	var p: Player = game.players.get(id)
	if p:
		p.jump_to(spot)
		if p.is_local:
			foothold = spot
		_put_back(spot)


@rpc("authority", "call_local", "reliable")
func _from_camp() -> void:
	for p: Pest in pests():
		_forget(p.peer_id)
	boss = null
	_start_over()
	var i := 0
	for p: Player in mages():
		var spot := place().spot_on(camp, i)
		p.jump_to(spot)
		p.rotation.y = place().looks_from(spot)
		i += 1
	game.sounds.play("coo", 0.0)


@rpc("authority", "call_local", "reliable")
func _summit() -> void:
	game.round_active = false
	game.match_over = true
	done[front] = true
	souls.clear()
	for id: int in _glyphs.keys():
		_drop_glyph(id)
	for p: Pest in pests():
		_forget(p.peer_id)
	for p: Player in mages():
		p.cancel_stroke()
		p.health = 100.0
	game.keeper.refill()
	place().make_camp(front)
	place().sunrise()
	game.sounds.play("win", -4.0)
	game.sounds.play("gong", -2.0)
	game.earn(TOP_COINS)
	if _start_leg == 0 and _start_boss == "":
		game.profile.win(Game.CLIMB)
	game._open_gates()
