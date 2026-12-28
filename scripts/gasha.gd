class_name Gasha
extends Yokai
## The Gashadokuro: a skeleton as tall as the towers, put together from everyone who never got home. First its two hands
## come for you, loose from everything, floating on soul fire: each can be broken, and until both are, nothing you do to
## the skull so much as scratches it. Then it has had enough, tears itself off its own neck, and comes to bite.
##
## Its body is the skull. The server says what the hands do; every machine works out for itself where that puts them.

const STANDS := Vector3(0, 6.2, -22.5)  # its chin, from the middle of the deck
const REST := Vector3(7.6, 2.3, -8.6)  # where a hand waits
const HAND := 0.25  # each has this part of all its health, the skull has the rest
const DROP := {"wind": 1.05, "falls": 0.17, "reach": 3.0, "damage": 26.0, "ring": 10.5, "ring_damage": 12.0, "lasts": 0.92, "stuck": 3.4, "second": 1.3}
const SWEEPS := {"wind": 1.05, "lasts": 1.4, "wide": 2.1, "damage": 20.0, "high": 1.0}
const BREATH := {"wait": 1.3, "between": 1.0, "apart": 2.7, "wide": 0.72, "damage": 15.0}
const BITE := {"wind": 1.15, "again": 1.3, "falls": 0.2, "reach": 3.9, "damage": 28.0, "ring": 9.0, "ring_damage": 12.0, "lasts": 0.76, "dazed": 3.6}
const STARE := {"wind": 0.8, "every": 0.28, "shots": 4}
const BONES := {"wait": 1.2, "between": 0.5, "rows": 8, "apart": 2.5, "size": 1.0, "damage": 13.0}
const OPEN := 1.5  # what a hit does when it is stuck in the floor

var hands: Array[Dictionary] = []
var left: Array[float] = [1.0, 1.0]  # of each hand
var loose := false  # the skull has come off
var _side := 0  # the hand that does it
var _way := 1.0  # the side a sweep comes from
var _lane := 0.0
var _was := 0.0  # where the sweeping hand was a step ago
var _jar: CollisionShape3D
var _bodies: Array[CollisionShape3D] = []
var _part := -1  # what was last hit, or nearly: a hand, or 2 for the skull
var _part_at := -1000


func _ready() -> void:
	super()
	_jar = get_children().filter(func(it: Node) -> bool: return it is CollisionShape3D)[0]
	for i in 2:
		hands.append({"doing": "rest", "spot": Vector3.ZERO, "age": 9.0, "lasts": 1.0, "from": Vector3.ZERO})
		hands[i].from = _goal_of(i)
		var body := StaticBody3D.new()  # you cannot walk through one that lies there
		body.top_level = true
		body.collision_mask = 0
		var node := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.2, 1.2, 3.6)
		node.shape = box
		node.disabled = true
		body.add_child(node)
		add_child(body)
		_bodies.append(node)


func turned() -> Basis:
	return Basis(Vector3.UP, game.climb.road.legs[deck].deck.yaw)


## A spot on or beside the deck, out in the world. -Z is where it stands.
func at(spot: Vector3) -> Vector3:
	return home + turned() * spot


func says(what: String) -> String:
	return {"raise": "groan", "reach": "rattle", "breath": "groan", "sweep": "throw", "rage": "groan", "loose": "groan", "loom": "groan", "bones": "rattle", "stare": "cackle"}.get(what, "")


func act(what: String) -> void:
	super(what)
	collision_layer |= 128  # your camera stays out of it as well
	if what == "loose" and not loose:
		loose = true
		var jar := CylinderShape3D.new()  # straight down to the floor, so nobody can stand inside its jaw
		jar.radius = 3.4
		jar.height = 6.0
		_jar.shape = jar
		_jar.position.y = 3.0
		(look as GashaLook).shed()


func is_airborne() -> bool:
	return false


func jump_to(_where: Vector3) -> void:
	pass  # nobody trades places with this


# --- What you hit ---

func whole(i: int) -> bool:
	return left[i] > 0.0


func _handless() -> bool:
	return not whole(0) and not whole(1)


func _heart() -> Vector3:
	return global_position + Vector3.UP * (3.5 if loose else 5.2)


## What a spell goes for: what it is about to hit, or else the hand that is up to something.
func _aimed() -> int:
	if _part >= 0 and Time.get_ticks_msec() - _part_at < 120 and (_part == 2 or whole(_part)):
		return _part
	return 2 if _handless() else _side if whole(_side) else 1 - _side


func chest_position() -> Vector3:
	var it := _aimed()
	return _heart() if it == 2 or hands.is_empty() else palm(it)


func distance_to_segment(a: Vector3, b: Vector3) -> float:
	var skull := _heart()
	var least := Geometry3D.get_closest_point_to_segment(skull, a, b).distance_to(skull) - (3.1 if loose else 4.5)
	var it := 2
	for i in 2:
		if whole(i):
			var where := palm(i)
			var far := Geometry3D.get_closest_point_to_segment(where, a, b).distance_to(where) - 1.7
			if far < least or far < 4.0 and least > 0.4:
				least = minf(least, far)
				it = i
	if least < 4.0:
		_part = it
		_part_at = Time.get_ticks_msec()
	return least


## For whoever comes down on it with both feet.
func below(who: Vector3) -> Vector3:
	var best := global_position
	var it := 2
	for i in 2:
		if whole(i) and ((palm(i) - who) * Vector3(1, 0, 1)).length() < ((best - who) * Vector3(1, 0, 1)).length():
			best = palm(i)
			it = i
	_part = it
	_part_at = Time.get_ticks_msec()
	return best


func crown() -> float:
	return _heart().y + (3.1 if loose else 4.5) if _aimed() == 2 else palm(_aimed()).y + 0.8


func girth() -> float:
	return (2.6 if loose else 4.0) if _aimed() == 2 else 1.7


func armoured() -> bool:
	return _aimed() == 2 and not loose


func bears(amount: float, _blast: bool) -> float:
	if amount > 900.0:
		return amount
	var it := _aimed()
	if it == 2:
		game.climb.server_struck_part(self, 2, 0.0)
		return amount * (OPEN if state == "dazed" else 1.0) if loose and state != "loose" else 0.0
	var share := full * HAND
	var takes := minf(amount * (OPEN if hands[it].doing == "stuck" else 1.0), left[it] * share)
	var now := left[it] - takes / share
	game.climb.server_struck_part(self, it, now if now > 0.004 else 0.0)
	if not whole(it):
		_lose_a_hand(it)
	return takes


## From the server, just before everyone sees the hit itself.
func struck_part(it: int, now: float) -> void:
	_part = it
	_part_at = Time.get_ticks_msec()
	if it == 2:
		return
	var had := left[it]
	left[it] = now
	(look as GashaLook).wound_hand(it, now)
	if had > 0.0 and now <= 0.0:
		game.climb.marks.clear(peer_id)  # whatever it was up to
		var where := palm(it)
		Effects.burst(game.effects, where, GLOW.gasha, 2.2)
		SpellLooks._crumble(game.effects, where, 1.6)
		game.sounds.play_at("smash", where, 4.0)
		game.sounds.play_at("boom", where, 1.0)
		(look as GashaLook).break_hand(it)


func _lose_a_hand(it: int) -> void:
	if _handless():
		_enter("loose", 3.0)
	else:
		_side = 1 - it
		_enter("rage", 1.6)
		if hands[_side].doing != "rest":
			game.climb.server_hand(self, _side, "rest", Vector3.ZERO, 0.9)


## Worse with one hand than with two; and the skull once it is half gone.
func _angry() -> bool:
	return health < full * (0.5 - HAND) if loose else not (whole(0) and whole(1))


# --- Hands ---

## From the server, by way of climb.gd.
func hand(i: int, what: String, spot: Vector3, lasts: float) -> void:
	var from := palm(i)
	hands[i] = {"doing": what, "spot": spot, "age": 0.0, "lasts": lasts, "from": from}
	if what == "stuck":
		SpellLooks._crumble(game.effects, spot + Vector3.UP * 0.3, 1.5)
		game.sounds.play_at("boom", spot, 0.0)


func _goal_of(i: int) -> Vector3:
	var one := hands[i]
	match one.doing:
		"hover": return one.spot + Vector3.UP * 6.5
		"slam", "stuck": return one.spot + Vector3.UP * 0.55
		"reach", "sweep": return one.spot + Vector3.UP * 0.5
	var side := -1.0 if i == 0 else 1.0
	var t: float = game.climb.clock + i * 2.0
	return at(REST * Vector3(side, 1, 1) + Vector3(0.5 * sin(t * 0.8), 0.45 * sin(t * 1.5), 0.4 * cos(t * 0.6)))


## Where the middle of that hand is.
func palm(i: int) -> Vector3:
	var one := hands[i]
	var part := clampf(one.age / one.lasts, 0.0, 1.0)
	match one.doing:
		"hover": part = smoothstep(0.0, 0.7, part)
		"slam": part *= part
		"stuck": part = 1.0
		"sweep": pass
		_: part = smoothstep(0.0, 1.0, part)
	var where: Vector3 = one.from.lerp(_goal_of(i), part)
	if one.doing == "stuck" and one.age > one.lasts - 0.8:  # it is coming loose
		where += Vector3(sin(one.age * 47.0), absf(sin(one.age * 39.0)), sin(one.age * 53.0)) * 0.07
	return where


func _process(delta: float) -> void:
	for i in 2:
		hands[i].age += delta
	super(delta)
	for i in 2:
		if whole(i):
			(look as GashaLook).hand(i, palm(i), hands[i].doing, turned())


func _physics_process(delta: float) -> void:
	super(delta)
	if loose:
		_make_room(delta)
	for i in 2:
		var lies: bool = whole(i) and hands[i].doing == "stuck"
		if lies == _bodies[i].disabled:
			_bodies[i].disabled = not lies
			(_bodies[i].get_parent() as Node3D).global_transform = Transform3D(turned(), hands[i].spot + Vector3.UP * 0.55)


## The skull is a wall, but not on its way to you, and never round you: first it shoulders you out. Every machine does this
## for its own mage.
func _make_room(delta: float) -> void:
	var me := game.local_player()
	var gap := (me.global_position - global_position) * Vector3(1, 0, 1)
	var under: bool = gap.length() < 3.85 and me.global_position.y < global_position.y + 5.0
	_jar.disabled = under or state in ["loom", "dive", "loose"]
	if under and not me.down and global_position.y < home.y + 1.5 and state == "dazed":
		var out := gap if gap.length() > 0.2 else (home - global_position) * Vector3(1, 0, 1)
		out = out.normalized() if out.length() > 0.2 else turned() * Vector3.BACK
		me.move_and_collide(out * delta * 11.0)


# --- What it wants (server only) ---

func _scheme(delta: float) -> void:
	velocity = Vector3.ZERO
	if loose:
		_hunt_them(delta)
		return
	var prey := _prey()
	match state:
		"raise":
			if _left <= 0.0:
				game.climb.server_hand(self, _side, "slam", hands[_side].spot, DROP.falls)
				_enter("fall", DROP.falls)
		"fall":
			if _left <= 0.0:
				_come_down_()
		"stuck":
			if _left <= 0.0:
				_let_go()
		"reach":
			if _left <= 0.0:
				_had.clear()
				game.climb.server_hand(self, _side, "sweep", at(Vector3(-_way * 12.5, 0, _lane)), SWEEPS.lasts)
				_was = ((palm(_side) - home) * turned()).x
				_enter("sweep", SWEEPS.lasts)
		"sweep":
			_sweep_them()
			_was = ((palm(_side) - home) * turned()).x
			if _left <= 0.0:
				_count += 1
				if _angry() and _count < 2 and prey:  # and back
					_reach_for(prey)
				else:
					_let_go()
		"breath", "rage":
			if _left <= 0.0:
				_let_go()
		_:
			if prey and _next <= 0.0:
				_tricks += 1
				_count = 0
				match _tricks % 4:
					1, 3: _raise_over(prey)
					2: _reach_for(prey)
					0: _breathe()


func _let_go() -> void:
	for i in 2:
		if whole(i) and hands[i].doing != "rest":
			game.climb.server_hand(self, i, "rest", Vector3.ZERO, 0.9)
	_next = 1.0 if _angry() else 1.5
	_enter("walk", 0.0)


## Where somebody will be in a moment, as seen from the middle of the deck.
func _ahead_of(prey: Player, seconds: float) -> Vector3:
	return (prey.global_position + prey._motion * Vector3(1, 0, 1) * seconds - home) * turned()


func _raise_over(prey: Player) -> void:
	var gap := _ahead_of(prey, 0.35)
	_side = 1 if gap.x > 0.0 else 0
	if not whole(_side):
		_side = 1 - _side
	var flat := Vector2(gap.x, maxf(gap.z, -7.5)).limit_length(roam - 1.4)
	var spot := at(Vector3(flat.x, 0, flat.y))
	var wait: float = DROP.wind if _count == 0 else DROP.second
	game.climb.server_hand(self, _side, "hover", spot, wait)
	game.climb.show_shadow.rpc(spot, DROP.reach, wait + DROP.falls)
	_enter("raise", wait)


func _come_down_() -> void:
	var spot: Vector3 = hands[_side].spot
	game.climb.server_hand(self, _side, "stuck", spot, DROP.stuck)
	_crash(spot, DROP)
	_count += 1
	var prey := _prey()
	if _angry() and _count < 2 and prey:  # once more
		_raise_over(prey)
	else:
		_enter("stuck", DROP.stuck)


## Something big hits the deck: whoever is under it, and then a ring.
func _crash(spot: Vector3, how: Dictionary) -> void:
	game.climb.server_ring(spot, how.ring, how.ring_damage, how.lasts, Color(0.5, 0.75, 1.0))
	for foe in game.foes_of(peer_id):
		var away := foe.global_position - spot
		if Vector2(away.x, away.z).length() < how.reach and absf(away.y) < 1.8:
			game.climb._rings[-1].had[foe.peer_id] = true
			if Vector2(away.x, away.z).length() < 0.6:  # right under it: out towards the middle
				away = home - spot if (home - spot).length() > 0.6 else turned() * Vector3.BACK
			var out := (away * Vector3(1, 0, 1)).normalized() * 16.0 + Vector3.UP * 5.0
			if foe.armor_time > 0.0:  # even stone skin cannot stay there
				game._push.rpc(foe.peer_id, out)
			_hit(foe, how.damage, out)


func _reach_for(prey: Player) -> void:
	if _count > 0:  # it is on the other side by now
		_way = -_way
	else:
		_side = 1 - _side if whole(1 - _side) else _side
		_way = -1.0 if _side == 0 else 1.0
	_lane = clampf(_ahead_of(prey, 0.0).z, -7.0, 8.0)
	game.climb.server_hand(self, _side, "reach", at(Vector3(_way * 12.5, 0, _lane)), SWEEPS.wind * 0.8)
	var half := sqrt(maxf(1.0, (roam + 0.6) * (roam + 0.6) - _lane * _lane))
	var from := at(Vector3(_way * half, 0, _lane))
	var way := turned() * Vector3(-_way, 0, 0)
	game.climb.marks.lay.rpc(peer_id, "bone", home.y, [[from.x, from.z, atan2(-way.x, -way.z), half * 2.0, SWEEPS.wide, SWEEPS.wind]], SWEEPS.wind, 0.0)
	_enter("reach", SWEEPS.wind)


## It throws you up and over itself, not through itself.
func _sweep_them() -> void:
	var it := (palm(_side) - home) * turned()
	for foe in game.foes_of(peer_id):
		var spot := (foe.global_position - home) * turned()
		if not _had.has(foe.peer_id) and spot.x > minf(it.x, _was) - 1.5 and spot.x < maxf(it.x, _was) + 1.5 and absf(spot.z - _lane) < SWEEPS.wide and spot.y < SWEEPS.high and spot.y > -1.0:
			_had[foe.peer_id] = true
			_hit(foe, SWEEPS.damage, turned() * Vector3(-_way, 0, 0) * 17.0 + Vector3.UP * 9.0)


## Cold fire from between its teeth, straight across the deck: first here, then in between.
func _breathe() -> void:
	var marks := []
	var way := turned() * Vector3.BACK
	var yaw := atan2(-way.x, -way.z)
	var first := randi() % 2
	for wave in 3 if _angry() else 2:
		for i in range(-3, 4):
			if posmod(i + wave + first, 2) == 0:
				var x: float = i * BREATH.apart
				var half := sqrt(maxf(1.0, (roam + 0.6) * (roam + 0.6) - x * x))
				var from := at(Vector3(x, 0, -half))
				marks.append([from.x, from.z, yaw, half * 2.0, BREATH.wide, BREATH.wait + BREATH.between * wave])
	game.climb.marks.lay.rpc(peer_id, "fire", home.y, marks, BREATH.between, BREATH.damage)
	_enter("breath", BREATH.wait + BREATH.between * (2 if _angry() else 1) + 0.6)


# --- The skull by itself (server only) ---

func _hunt_them(delta: float) -> void:
	var prey := _prey()
	var t: float = game.climb.clock
	var goal := at(Vector3(4.5 * sin(t * 0.55), 1.7 + 0.5 * sin(t * 1.7), -11.5))  # it hangs over the rim
	var rate := 3.0
	match state:
		"loose":
			goal = at(STANDS + Vector3.UP * 2.5 * smoothstep(0.0, 1.0, 3.0 - _left)) if _left > 1.3 else goal
			if _left <= 0.0:
				_next = 0.4
				_tricks = 0
				_enter("walk", 0.0)
		"loom":
			goal = _goal + Vector3.UP * 6.0
			rate = 5.5
			if _left <= 0.0:
				_origin = global_position
				_enter("dive", BITE.falls)
		"dive":
			var part := 1.0 - clampf(_left / BITE.falls, 0.0, 1.0)
			global_position = _origin.lerp(_goal, part * part)
			if _left <= 0.0:
				_bite(prey)
			return
		"dazed":
			global_position = _goal
			if _left <= 0.0:
				_rest(0.7)
			return
		"stare":
			if _left <= 0.0 and prey and _count > 0:
				_count -= 1
				_left = STARE.every
				var eye := _heart() + global_basis * Vector3(1.2 if _count % 2 else -1.2, -0.3, -3.6)
				_shoot("foxfire", prey.chest_position() + prey._motion * Vector3(1, 0, 1) * 0.4, eye)
			elif _left <= 0.0:
				_rest(0.9)
		"breath", "bones":
			goal = at(Vector3(0, 1.4, -11.5))
			if _left <= 0.0:
				_rest(0.8)
		_:
			if prey and _next <= 0.0:
				_tricks += 1
				_count = 0
				match _tricks % 6:
					1, 3, 5: _loom_over(prey)
					2:
						_count = STARE.shots * (2 if _angry() else 1)
						_enter("stare", STARE.wind)
					4: _breathe()
					0: _rain_bones()
	var high := lerpf(global_position.y, goal.y, 1.0 - exp(-delta * rate * (2.0 if state == "loom" else 1.0)))  # up first
	global_position = global_position.lerp(goal, 1.0 - exp(-delta * rate))
	global_position.y = high
	_face(_flat_to(prey.global_position) if prey and state not in ["breath", "bones"] else turned() * Vector3.BACK, delta, 5.0)


func _rest(seconds: float) -> void:
	_next = seconds * (0.6 if _angry() else 1.0)
	_enter("walk", 0.0)


func _loom_over(prey: Player) -> void:
	var gap := _ahead_of(prey, 0.35)
	var flat := Vector2(gap.x, gap.z).limit_length(roam - 2.6)
	_goal = at(Vector3(flat.x, 0, flat.y))
	var wait: float = BITE.wind if _count == 0 else BITE.again
	game.climb.show_shadow.rpc(_goal, BITE.reach, wait + BITE.falls)
	_enter("loom", wait)


func _bite(prey: Player) -> void:
	_crash(_goal, BITE)
	game.climb.crunch.rpc(_goal)
	_count += 1
	if _angry() and _count < 2 and prey:
		_loom_over(prey)
	else:
		_enter("dazed", BITE.dazed)


## What is left of its hands comes down, row after row, from the skull to the far rim. Stand between two, or run through.
func _rain_bones() -> void:
	var marks := []
	for row: int in BONES.rows:
		var z: float = -8.75 + BONES.apart * row
		var shift := randf_range(-0.5, 0.5) * 3.6
		for i in range(-3, 4):
			var spot := Vector3(i * 3.6 + shift, 0, z)
			if spot.length() < roam + 0.3:
				var where := at(spot)
				marks.append([where.x, where.z, 0.0, BONES.size, 0.0, BONES.wait + BONES.between * row])
				if _angry() and i % 2 == 0 and row > 0:  # and some that are late
					var late := at(spot + Vector3(1.8, 0, -BONES.apart * 0.5))
					marks.append([late.x, late.z, 0.0, BONES.size * 0.8, 0.0, BONES.wait + BONES.between * (row + 0.5)])
	game.climb.marks.lay.rpc(peer_id, "bones", home.y, marks, BONES.wait, BONES.damage)
	_enter("bones", BONES.wait + BONES.between * BONES.rows + 0.3)
