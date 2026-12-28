class_name Yokai
extends Pest
## What lives on the Monkey Road. The server moves them, as it does the pests of the Night Shift; how they look is in
## yokai_look.gd. Umbrellas hop at you, lanterns spit fire from above, and some vending machines only pretend. An oni, a
## lucky cat and a fox are bosses; so are a daruma and a skeleton as big as a tower, which have files of their own. All
## of them can be shoved off the edge, except the bosses.

const GLOW := {"umbrella": Color(0.8, 0.3, 0.6), "lantern": Color(1.0, 0.55, 0.15), "vendor": Color(0.35, 0.8, 1.0),
	"oni": Color(1.0, 0.25, 0.12), "cat": Color(1.0, 0.8, 0.3), "fox": Color(0.4, 0.65, 1.0), "daruma": Color(1.0, 0.3, 0.12), "gasha": Color(0.45, 0.75, 1.0)}
const BOSSES_: Array[String] = ["oni", "cat", "daruma", "fox", "gasha"]
const HOP := {"up": 4.6, "wind": 0.5, "from": 3.6, "speed": 8.5, "damage": 9.0, "knock": 9.0, "rest": 1.2}
const SPIT := {"every": 3.0, "wind": 0.8, "reach": 16.0, "high": 2.3}
const VENDOR := {"wakes": 6.5, "wind": 0.8, "cans": 3, "between": 0.28, "rest": 2.0, "reach": 18.0}
const SLAM_ := {"wind": 0.85, "reach": 2.9, "damage": 26.0, "ring": 9.5, "ring_damage": 14.0, "ring_lasts": 1.0, "rest": 1.1}
const SPIN := {"wind": 0.7, "lasts": 2.4, "speed": 6.0, "damage": 15.0, "reach": 2.4, "rest": 2.2}
const HEAVE := {"wind": 0.95, "from": 6.0, "patience": 3.5, "rest": 0.7}
const POUNCE_ := {"wind": 0.6, "lasts": 0.95, "damage": 22.0, "reach": 2.9, "rest": 1.3}
const BECKON := {"wind": 0.5, "lasts": 1.7, "pull": 1.05, "swipe": 3.1, "damage": 20.0}
const TOSS := {"wind": 0.7, "fan": 5, "rest": 0.9}
const FLAMES := {"wind": 0.8, "between": 0.22, "rest": 1.2}
const STOMPS := {"wind": 0.75, "between": 0.45, "down": 0.32, "reach": 11.5, "lasts": 1.25, "damage": 11.0, "rest": 1.0}  # skip rope
const CRACKS := {"many": 5, "fan": 34.0, "wide": 0.55, "long": 12.0, "wait": 1.3, "damage": 15.0}
const RAIN := {"cell": 3.0, "size": 1.6, "wait": 1.25, "between": 1.05, "damage": 14.0}  # like a chessboard
const STAR := {"wind": 1.0, "between": 0.85, "wide": 0.55, "damage": 14.0, "rest": 0.8}
const WHEEL := {"wind": 1.1, "lasts": 6.0, "speed": 1.05, "damage": 13.0}
const SWEEP := {"wind": 0.6, "reach": 3.8, "damage": 18.0, "knock": 13.0, "rest": 0.9}

## "home" is the middle of where it belongs.
var roam := 6.0
var deck := -1  # the leg whose deck it guards, or -1

var _next := 1.5  # until it does something again
var _count := 0
var _goal := Vector3.ZERO
var _origin := Vector3.ZERO
var _chase := 0.0
var _raged := false
var _had := {}
var _tricks := 0  # so they come in turn, and you see them all
var _then := ""  # what the fox does when it is back
var _wheel := {}


static func appear(game_: Game, id: int, what: String, luck: int) -> Yokai:
	var p: Yokai = Daruma.new() if what == "daruma" else Gasha.new() if what == "gasha" else Yokai.new()
	p.game = game_
	p.kind = what
	p.luck_ = luck
	p.peer_id = id
	p.name = str(id)
	p.is_bot = true
	p.set_multiplayer_authority(1)
	var data: Dictionary = KINDS[what]
	p.full = data.health
	p.health = p.full
	p.collision_layer = 2
	p.collision_mask = 1 if what not in ["lantern", "fox", "gasha"] else 0
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = data.wide
	tube.height = maxf(data.tall, data.wide * 2.0)
	shape.shape = tube
	shape.position.y = tube.height / 2.0
	p.add_child(shape)
	p.look = DarumaLook.new(what, luck) if what == "daruma" else GashaLook.new(what, luck) if what == "gasha" else YokaiLook.new(what, luck)
	p.add_child(p.look)
	p.state = "sleep" if what == "vendor" else "walk"
	p.look.act(p.state)
	p._turn = 1.0 if luck % 2 else -1.0
	p._next = 0.8 + (luck % 10) * 0.12
	return p


func is_boss() -> bool:
	return kind in BOSSES_


## What you hear when it begins something.
func says(what: String) -> String:
	match what:
		"wind": return {"umbrella": "flap", "vendor": "clunk", "oni": "oni"}.get(kind, "")
		"wake": return "rattle"
		"swing": return "stomp"
		"spin": return "whirlwind"
		"crouch", "beckon": return "meow"
		"swipe": return "throw"
		"flames", "rear", "wheel": return "yip"
		"lift": return "grunt"
		"call": return "meow"
	return ""


func solid() -> bool:
	return state != "gone"


func is_airborne() -> bool:
	return kind == "lantern" or state == "leap" or (not is_boss() and not is_on_floor())


func push(force: Vector3) -> void:
	if is_boss() or kind == "vendor" and state == "sleep":
		return
	super(force * (0.7 if kind == "vendor" else 1.0))


func bears(amount: float, _blast: bool) -> float:
	return amount


func armoured() -> bool:
	return false


func jump_to(where: Vector3) -> void:
	super(where)
	collision_mask = 1 if kind not in ["lantern", "fox"] else 0


func act(what: String) -> void:
	state = what
	look.act(what)
	collision_layer = 2 if solid() else 0


func _process(delta: float) -> void:
	look.hurt = clampf(1.0 - health / full, 0.0, 1.0)
	if kind == "fox":
		var near: Player = null
		for foe in game.foes_of(peer_id):
			if near == null or foe.global_position.distance_to(global_position) < near.global_position.distance_to(global_position):
				near = foe
		(look as YokaiLook).gaze = to_local(near.chest_position()) if near else Vector3(0, 1.5, -5)
	look.move(delta, (_motion * Vector3(1, 0, 1)).length())


# --- What it wants (server only) ---

func _enter(what: String, seconds: float) -> void:
	_left = seconds
	game.climb.server_act(self, what)


## Nobody on another piece of the road.
func _prey() -> Player:
	var best: Player = null
	for foe in game.foes_of(peer_id):
		if foe.cloak_time > 0.0 or (deck >= 0 and not _within(foe.global_position, 2.5)):
			continue
		if best == null or foe.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = foe
	return best


func _within(where: Vector3, spare := 0.0) -> bool:
	var gap := where - home
	return Vector2(gap.x, gap.z).length() < roam * 1.3 + spare and absf(gap.y) < 9.0


func _stay() -> void:
	if global_position.y < home.y - 7.0:
		game.climb.server_lost(self)


## Walks, but never over the edge by itself.
func _go(way: Vector3, speed: float, delta: float) -> void:
	var out := _flat_to(home) * -1.0
	if out.length() > roam - 0.4 and way.dot(out) > 0.0:
		way -= out.normalized() * way.dot(out.normalized())
	super(way, speed, delta)


func _hit(foe: Player, damage: float, force: Vector3) -> void:
	if foe.armor_time <= 0.0:
		game._push.rpc(foe.peer_id, force)
	game._server_damage(foe, damage, false, self)


func _shoot(shot: String, at: Vector3, from := chest_position()) -> void:
	game.server_shoot(peer_id, shot, from, at, 0.0)


func _think(delta: float) -> void:
	_left -= delta
	_next -= delta
	if root_time > 0.0 and is_boss():  # a trident holds it for a moment, no longer
		root_time = minf(root_time, 0.6)
	match kind:
		"umbrella": _hop(delta)
		"lantern": _hang(delta)
		"vendor": _sell(delta)
		"oni": _rampage(delta)
		"cat": _be_lucky(delta)
		"fox": _trick(delta)
		_: _scheme(delta)


## For those with a file of their own.
func _scheme(_delta: float) -> void:
	pass


func _hop(delta: float) -> void:
	var prey := _prey()
	var gap := _flat_to(prey.global_position) if prey else Vector3.ZERO
	match state:
		"wind":
			_face(gap, delta)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_aim = -global_basis.z
				velocity.y = 4.0
				_struck = false
				_enter("lunge", 0.55)
			return
		"lunge":
			_go(_aim, HOP.speed, delta)
			for foe in game.foes_of(peer_id):
				if not _struck and foe.distance_to_segment(chest_position(), chest_position() + _aim * 0.5) < 0.45:
					_struck = true
					_hit(foe, HOP.damage, _aim * HOP.knock + Vector3.UP * 3.0)
			if _left <= 0.0:
				_enter("tired", HOP.rest)
			return
		"tired":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_enter("walk", 0.0)
			return
	if prey == null:
		gap = _flat_to(home)
		if gap.length() < 1.5:
			_go(Vector3.ZERO, 0.0, delta)
			return
	elif gap.length() < HOP.from and _next <= 0.0 and is_on_floor() and absf(prey.global_position.y - global_position.y) < 1.6:
		_next = 1.8
		_enter("wind", HOP.wind)
		return
	_face(gap, delta)
	if is_on_floor() and _left <= 0.0:
		_left = 0.62
		velocity.y = HOP.up
	_go(gap.normalized() if not is_on_floor() or velocity.y > 0.0 else Vector3.ZERO, KINDS.umbrella.speed, delta)


func _hang(delta: float) -> void:
	var prey := _prey()
	var there := prey and prey.global_position.distance_to(global_position) < SPIT.reach
	_turn = _turn if randf() > 0.004 else -_turn
	var beat := Time.get_ticks_msec() / 1000.0 * 0.5 * _turn + peer_id
	var spot := home + Vector3(sin(beat), 0, cos(beat)) * roam * 0.75
	spot.y = home.y + SPIT.high + (clampf(prey.global_position.y - home.y, -3.0, 6.0) if there else 0.0)
	var slow := (0.45 if slow_time > 0.0 else 1.0) * (0.0 if root_time > 0.0 else 0.25 if state != "walk" else 1.0)
	var way := spot - global_position
	global_position += way.limit_length(1.0) * KINDS.lantern.speed * slow * delta + _shove * delta
	_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 3.0))
	if there:
		_face(_flat_to(prey.global_position), delta)
	match state:
		"wind":
			if _left <= 0.0:
				if there and game._open_between(chest_position(), prey.chest_position()):
					_shoot("ember", prey.chest_position() + prey._motion * Vector3(1, 0, 1) * 0.35)
				_next = SPIT.every * randf_range(0.8, 1.3)
				_enter("walk", 0.0)
		_:
			if there and _next <= 0.0:
				_enter("wind", SPIT.wind)


func _sell(delta: float) -> void:
	_go(Vector3.ZERO, 0.0, delta)
	var prey := _prey()
	match state:
		"sleep":
			if health < full or (prey and prey.global_position.distance_to(global_position) < VENDOR.wakes):
				_enter("wake", 0.7)
		"wind":
			if prey:
				_face(_flat_to(prey.global_position), delta, 5.0)
			if _left <= 0.0:
				_count = 0
				_enter("fire", VENDOR.cans * VENDOR.between)
		"fire":
			if prey:
				_face(_flat_to(prey.global_position), delta, 3.0)
			if _count < VENDOR.cans and _left < (VENDOR.cans - _count) * VENDOR.between - 0.05:
				_count += 1
				if prey:
					var from := global_position + Vector3.UP * 0.75 - global_basis.z * 0.75
					var far := from.distance_to(prey.chest_position())
					_shoot("can", prey.chest_position() + Vector3.UP * far * far * 0.0125 + prey._motion * Vector3(1, 0, 1) * 0.25 * _count / 2.0, from)
			if _left <= 0.0:
				_next = VENDOR.rest
				_enter("walk", 0.0)
		_:
			if prey:
				_face(_flat_to(prey.global_position), delta, 3.0)
			if _left <= 0.0 and _next <= 0.0 and prey and prey.global_position.distance_to(global_position) < VENDOR.reach:
				_enter("wind", VENDOR.wind)


## Half its health gone, and now it means it.
func _angry() -> bool:
	return health < full * 0.5


func _rampage(delta: float) -> void:
	var prey := _prey()
	var gap := _flat_to(prey.global_position) if prey else _flat_to(home)
	match state:
		"wind":  # the club goes up
			if _left > 0.25:
				_face(gap, delta, 5.0)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_club()
		"swing":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				if _angry() and _count == 0 and prey:  # and once more
					_count = 1
					_enter("wind", SLAM_.wind * 0.75)
				else:
					_enter("walk", 0.0)
		"twist":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_had.clear()
				_enter("spin", SPIN.lasts)
		"spin":
			_go(gap.normalized(), SPIN.speed, delta)
			for foe in game.foes_of(peer_id):
				var away := foe.global_position - global_position
				if not _had.has(foe.peer_id) and Vector2(away.x, away.z).length() < SPIN.reach and absf(away.y) < 1.6:
					_had[foe.peer_id] = true
					_hit(foe, SPIN.damage, (away * Vector3(1, 0, 1)).normalized() * 12.0 + Vector3.UP * 5.0)
			if _left <= 0.0:
				_enter("dizzy", SPIN.rest)
		"heave":
			_face(gap, delta, 6.0)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				if prey:
					var from := global_position + Vector3.UP * 3.0 - global_basis.z * 0.9
					var at := prey.global_position + prey._motion * Vector3(1, 0, 1) * from.distance_to(prey.global_position) / 17.0
					_shoot("rubble", at + Vector3.UP * pow(from.distance_to(at) / 17.0, 2.0) * 5.5, from)
				_enter("thrown", HEAVE.rest)
		"lift":  # a foot goes up, and comes down so hard that the floor jumps. More than once.
			_face(gap, delta, 2.0)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_count += 1
				_enter("stomp", STOMPS.down)
				game.climb.server_ring(global_position - global_basis.z * 0.4, STOMPS.reach, STOMPS.damage, STOMPS.lasts)
		"stomp":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				if _count < (4 if _angry() else 3):
					_enter("lift", STOMPS.between)
				else:
					_next = 0.8
					_enter("thrown", STOMPS.rest)
		"dizzy", "thrown":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_enter("walk", 0.0)
		_:
			_face(gap, delta, 5.0)
			_chase += delta
			if prey and _next <= 0.0:
				if gap.length() < SLAM_.reach:
					_chase = 0.0
					_count = 0
					_next = 1.6
					_tricks += 1
					if _tricks % 3 == 0:
						_enter("lift", STOMPS.wind)
					elif _angry() and _tricks % 3 == 1:
						_enter("twist", SPIN.wind)
					else:
						_enter("wind", SLAM_.wind)
					return
				if gap.length() > HEAVE.from and _chase > HEAVE.patience:
					_chase = 0.0
					_next = 1.0
					_tricks += 1
					_count = 0
					if _tricks % 2:
						_enter("heave", HEAVE.wind)
					else:
						_enter("lift", STOMPS.wind)
					return
			_go(gap.normalized() if gap.length() > 1.6 else Vector3.ZERO, KINDS.oni.speed * (1.3 if _angry() else 1.0), delta)


func _club() -> void:
	_enter("swing", SLAM_.rest)
	var spot := global_position - global_basis.z * 1.9
	game.climb.server_ring(spot, SLAM_.ring, SLAM_.ring_damage, SLAM_.ring_lasts)
	if _count == 1 or not _angry():  # and the floor splits: first jump, then get between the cracks
		var marks := []
		for i: int in CRACKS.many:
			var yaw := rotation.y + deg_to_rad((i - (CRACKS.many - 1) / 2.0) * CRACKS.fan)
			marks.append([spot.x, spot.z, yaw, _room(spot, yaw, CRACKS.long), CRACKS.wide, CRACKS.wait])
		game.climb.marks.lay.rpc(peer_id, "crack", home.y, marks, CRACKS.wait, CRACKS.damage)
	for foe in game.foes_of(peer_id):
		var away := foe.global_position - spot
		if Vector2(away.x, away.z).length() < 1.7 and absf(away.y) < 1.8:
			game.climb._rings[-1].had[foe.peer_id] = true  # once is enough
			_hit(foe, SLAM_.damage, -global_basis.z * 10.0 + Vector3.UP * 5.0)


## How far a line can go from there before it falls off the deck.
func _room(from: Vector3, yaw: float, most: float) -> float:
	var out := Vector2(from.x - home.x, from.z - home.z)
	var way := Vector2(-sin(yaw), -cos(yaw))
	var edge := roam + 0.5
	var b := out.dot(way)
	return clampf(-b + sqrt(maxf(0.0, b * b - out.length_squared() + edge * edge)), 1.0, most)


## It calls for money, and it comes: first on the white squares, then on the black ones.
func _call_the_coins() -> void:
	var marks := []
	var turned := Basis(Vector3.UP, game.climb.road.legs[deck].deck.yaw if deck >= 0 else 0.0)
	var half := int(roam / RAIN.cell)
	var first := randi() % 2
	for wave in 3 if _angry() else 2:
		for i in range(-half, half + 1):
			for k in range(-half, half + 1):
				if posmod(i + k + first + wave, 2) == 0:
					var spot := home + turned * Vector3(i, 0, k) * RAIN.cell
					marks.append([spot.x, spot.z, 0.0, RAIN.size, 0.0, RAIN.wait + RAIN.between * wave])
	game.climb.marks.lay.rpc(peer_id, "coin", home.y, marks, RAIN.between, RAIN.damage)
	_enter("call", RAIN.wait + RAIN.between * (2 if _angry() else 1) + 0.6)


func _be_lucky(delta: float) -> void:
	var prey := _prey()
	var gap := _flat_to(prey.global_position) if prey else _flat_to(home)
	if state != "leap":
		_go(Vector3.ZERO, 0.0, delta)
	match state:
		"crouch":
			_face(gap, delta, 6.0)
			if _left <= 0.0:
				_origin = global_position
				_goal = prey.global_position if prey else home
				var off := (_goal - home) * Vector3(1, 0, 1)
				_goal = home + off.limit_length(roam - 0.6)
				game.climb.show_shadow.rpc(_goal, POUNCE_.reach, POUNCE_.lasts)
				_enter("leap", POUNCE_.lasts)
		"leap":
			var part := clampf(1.0 - _left / POUNCE_.lasts, 0.0, 1.0)
			global_position = _origin.lerp(_goal, part) + Vector3.UP * 5.0 * 4.0 * part * (1.0 - part)
			if part >= 1.0:
				_come_down()
		"beckon":
			_face(gap, delta, 3.0)
			if _left < BECKON.lasts:
				for foe in game.foes_of(peer_id):
					var way := (global_position - foe.global_position) * Vector3(1, 0, 1)
					if way.length() > 1.8 and foe.armor_time <= 0.0 and _within(foe.global_position, 1.0) and Engine.get_physics_frames() % 6 == 0:
						game._push.rpc(foe.peer_id, way.normalized() * BECKON.pull)
			if _left <= 0.0:
				_enter("swipe", 0.7)
				for foe in game.foes_of(peer_id):
					var away := foe.global_position - global_position
					var flat := away * Vector3(1, 0, 1)
					if flat.length() < BECKON.swipe and absf(away.y) < 1.6 and flat.normalized().dot(-global_basis.z) > 0.0:
						_hit(foe, BECKON.damage, flat.normalized() * 13.0 + Vector3.UP * 5.0)
		"toss":
			_face(gap, delta, 5.0)
			if _left <= 0.0:
				if prey:
					var from := global_position + Vector3.UP * 1.7 - global_basis.z * 1.3
					for i in TOSS.fan:
						var way := prey.chest_position() - from
						_shoot("koban", from + way.rotated(Vector3.UP, deg_to_rad((i - (TOSS.fan - 1) / 2.0) * 13.0)), from)
				_enter("rest", TOSS.rest)
		"swipe", "rest", "land", "call":
			if _left <= 0.0:
				if state == "land" and _count < (3 if _angry() else 1) and prey:
					_count += 1
					_enter("crouch", 0.3)
				else:
					_next = 0.5
					_enter("walk", 0.0)
		_:
			_face(gap, delta, 4.0)
			if prey and _next <= 0.0:
				_count = 0
				_tricks += 1
				var roll := randf() if _tricks % 3 else -1.0
				if _tricks % 3 == 1:
					_enter("crouch", POUNCE_.wind)
				elif roll < 0.0:
					_call_the_coins()
				elif gap.length() > 5.5 and roll < 0.45:
					_enter("toss", TOSS.wind)
				elif roll < 0.7:
					_enter("beckon", BECKON.wind + BECKON.lasts)
				else:
					_enter("crouch", POUNCE_.wind)


func _come_down() -> void:
	global_position = _goal
	velocity = Vector3.ZERO
	_enter("land", POUNCE_.rest)
	game.climb.server_ring(_goal, 9.0, 10.0, 1.05)
	for foe in game.foes_of(peer_id):
		var away := foe.global_position - _goal
		if Vector2(away.x, away.z).length() < POUNCE_.reach and absf(away.y) < 1.3:
			game.climb._rings[-1].had[foe.peer_id] = true
			_hit(foe, POUNCE_.damage, (away * Vector3(1, 0, 1)).normalized() * 12.0 + Vector3.UP * 5.0)


## The nine-tailed one. It stalks round you, and what it draws on the floor is worse than its teeth.
func _trick(delta: float) -> void:
	var prey := _prey()
	var gap := _flat_to(prey.global_position) if prey else _flat_to(home)
	if _angry() and not _raged:  # it calls some lights
		_raged = true
		for i in 2:
			game.climb._server_appear("lantern", home + Vector3(3.0 * (1 if i else -1), 1.0, 0), deck)
	match state:
		"gone":
			if _left <= 0.0:
				_come_back(prey)
		"flames":
			_face(gap, delta, 5.0)
			var many := 5 if _angry() else 3
			if _left <= 0.0 and prey and _count < many:
				var side := global_basis.x * (_count - (many - 1) / 2.0) * 0.8
				var from := chest_position() + Vector3.UP * 0.9 + side
				_shoot("foxfire", from + (prey.chest_position() - from).normalized() * 4.0 + side * 2.0, from)
				_count += 1
				_left = FLAMES.between
			elif _left <= 0.0:
				_next = FLAMES.rest
				_count = 0
				_enter("walk", 0.0)
		"wind":
			if _left > 0.2:
				_face(gap, delta, 6.0)
			if _left <= 0.0:
				_enter("sweep", SWEEP.rest)
				for foe in game.foes_of(peer_id):
					var away := foe.global_position - global_position
					var flat := away * Vector3(1, 0, 1)
					if flat.length() < SWEEP.reach and absf(away.y) < 1.1 and not foe.is_airborne():  # over the tails is fine
						_hit(foe, SWEEP.damage, flat.normalized() * SWEEP.knock + Vector3.UP * 4.0)
		"rear":  # up on its hind legs
			if _left > 0.3:
				_face(gap, delta, 3.0)
			if _left <= 0.0:
				_enter("pound", STAR.between * (2 if _angry() else 1) + STAR.rest)
		"wheel":
			_wheel.age += delta
			rotation.y = FloorMarks.yaw_of(_wheel)
			if _left <= 0.0:
				_next = 1.0
				_enter("walk", 0.0)
		"pound", "sweep":
			if _left <= 0.0:
				_enter("walk", 0.0)
		_:
			_stalk(gap, delta)
			_chase += delta
			if prey == null or _next > 0.0:
				return
			if gap.length() < SWEEP.reach - 0.4 and _count < 2:
				_count += 1
				_next = 1.1
				game.climb.marks.lay.rpc(peer_id, "sweep", home.y, [[global_position.x, global_position.z, 0.0, SWEEP.reach, 0.0, SWEEP.wind]], SWEEP.wind, 0.0)
				_enter("wind", SWEEP.wind)
			elif _chase > 1.5:
				_chase = 0.0
				_count = 0
				_next = 0.9
				_tricks += 1
				match _tricks % 3:
					1: _draw_star(gap)
					2: _vanish("wheel")
					0: _vanish("flames")


func _vanish(then: String) -> void:
	_then = then
	game.climb.puff.rpc(chest_position())
	_enter("gone", 0.55)


func _come_back(prey: Player) -> void:
	_count = 0
	if _then == "wheel":  # in the middle, with you between two of the hands
		var hands := 3 if _angry() else 2
		global_position = home
		var yaw := PI / hands
		if prey:
			var gap := _flat_to(prey.global_position)
			yaw += atan2(-gap.x, -gap.z)
		_wheel = {"yaw": yaw, "speed": WHEEL.speed * _turn, "wait": WHEEL.wind, "age": 0.0}
		rotation.y = yaw
		game.climb.marks.turn.rpc(peer_id, home, yaw, hands, roam + 0.4, WHEEL.speed * _turn, WHEEL.wind, WHEEL.lasts, WHEEL.damage)
		_turn = -_turn
		game.climb.puff.rpc(chest_position())
		_enter("wheel", WHEEL.wind + WHEEL.lasts + 0.3)
		return
	var turn := randf() * TAU
	if prey:  # not on top of you
		turn = atan2(prey.global_position.x - home.x, prey.global_position.z - home.z) + PI + randf_range(-1.1, 1.1)
	global_position = home + Vector3(sin(turn), 0, cos(turn)) * roam * randf_range(0.45, 0.85)
	_face(_flat_to(prey.global_position) if prey else Vector3.FORWARD, 1.0, 1.0)
	game.climb.puff.rpc(chest_position())
	_enter("flames", FLAMES.wind)


## Lines of fire from its paws in every direction, and then once more in between.
func _draw_star(gap: Vector3) -> void:
	var marks := []
	var many := 8 if _angry() else 6
	var first := atan2(-gap.x, -gap.z)
	for wave in 3 if _angry() else 2:
		for i in many:
			var yaw := first + TAU * (i + 0.5 * (wave % 2)) / many
			marks.append([global_position.x, global_position.z, yaw, _room(global_position, yaw, 20.0), STAR.wide, STAR.wind + STAR.between * wave])
	game.climb.marks.lay.rpc(peer_id, "fire", home.y, marks, STAR.between, STAR.damage)
	_enter("rear", STAR.wind)


## Nose first, in wide turns, never backwards or sideways: it only looks at you.
func _stalk(gap: Vector3, delta: float) -> void:
	var to := gap.normalized()
	var round_ := to.cross(Vector3.UP) * _turn
	var want := round_ + to * clampf((gap.length() - 4.5) * 0.5, -0.9, 1.6)
	var out := (global_position - home) * Vector3(1, 0, 1)
	if out.length() > roam * 0.8:
		want -= out.normalized() * 1.6 * smoothstep(roam * 0.8, roam, out.length())
	_face(want, delta, 3.2)
	var pace: float = KINDS.fox.speed * (1.25 if _angry() else 1.0) * (0.45 if slow_time > 0.0 else 1.0) * (0.0 if root_time > 0.0 else 1.0)
	out -= global_basis.z * pace * delta
	global_position = home + out.limit_length(roam)
