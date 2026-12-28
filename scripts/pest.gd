class_name Pest
extends Player
## Something that comes out of the forest during the Night Shift. To the spells it is one more mage, so whatever hits a
## mage hits it too. The server moves it (see night_shift.gd); the looks are in pest_look.gd. A "boss" has no body of
## its own: it stands in for the hunter (see hunt.gd), and makes it one that can be killed.

const KINDS := {
	"imp": {"health": 12.0, "speed": 4.7, "wide": 0.3, "tall": 0.85, "coins": 1},
	"pumpkin": {"health": 36.0, "speed": 1.7, "wide": 0.68, "tall": 1.5, "coins": 3},
	"ghost": {"health": 20.0, "speed": 3.2, "wide": 0.42, "tall": 1.7, "coins": 2},
	# On the Monkey Road; see yokai.gd
	"umbrella": {"health": 20.0, "speed": 4.4, "wide": 0.34, "tall": 1.75, "coins": 1},
	"lantern": {"health": 14.0, "speed": 2.6, "wide": 0.44, "tall": 1.35, "coins": 1},
	"vendor": {"health": 34.0, "speed": 0.0, "wide": 0.6, "tall": 2.1, "coins": 3},
	"oni": {"health": 190.0, "speed": 3.5, "wide": 0.8, "tall": 3.1, "coins": 15},
	"cat": {"health": 190.0, "speed": 0.0, "wide": 1.05, "tall": 2.9, "coins": 15},
	"fox": {"health": 280.0, "speed": 4.0, "wide": 0.7, "tall": 2.4, "coins": 30},
	"daruma": {"health": 140.0, "speed": 2.2, "wide": 1.15, "tall": 2.45, "coins": 15},
	"gasha": {"health": 400.0, "speed": 0.0, "wide": 4.6, "tall": 10.6, "coins": 30},
	"boss": {"health": 240.0, "speed": 0.0, "wide": 0.55, "tall": 2.3, "coins": 25},
}
const POT_REACH := 1.95  # from the middle of the cauldron
const GRAB := {"wind": 0.28, "reach": 1.7, "damage": 4.0}
const SCRATCH := {"every": 0.85, "harm": 1.6}
const SLAM := {"wind": 0.55, "rest": 1.1, "harm": 4.0, "reach": 2.0, "damage": 14.0, "knock": 9.0}
const DASH := {"wind": 0.85, "lasts": 0.6, "speed": 11.5, "rest": 1.4, "damage": 14.0, "harm": 5.0}
const BLAST := 2.0  # what a blast does to a pumpkin
const DENT := 0.5  # and anything else, until the plates fall off at half its health

var kind := "imp"
var luck_ := 0  # what its looks and habits were drawn from, for a friend who comes in later
var full := 1.0  # its health at the start
var loot := 0  # coins it took from "victim"
var victim := 0
var state := "run"
var look: PestLook

var _greedy := false
var _left := 0.0
var _aim := Vector3.ZERO
var _turn := 1.0
var _struck := false
var _moan := 0.0


func _init() -> void:
	_lights.free()  # those are for mages
	_lights = null


static func hatch(game_: Game, id: int, what: String, luck: int) -> Pest:
	var p := Pest.new()
	p.game = game_
	p.kind = what
	p.luck_ = luck
	p.peer_id = id
	p.name = str(id)
	p.is_bot = true
	p.set_multiplayer_authority(1)
	p.full = KINDS[what].health
	p.health = p.full
	p.collision_layer = 2
	p.collision_mask = 1
	var data: Dictionary = KINDS[what]
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = data.wide
	tube.height = maxf(data.tall, data.wide * 2.0)
	shape.shape = tube
	shape.position.y = tube.height / 2.0
	shape.name = "Shape"
	p.add_child(shape)
	p._greedy = luck % 5 < 3
	p._turn = 1.0 if luck % 2 else -1.0
	p._left = 1.0 + luck % 7 * 0.3
	if what != "boss":
		p.look = PestLook.new(what, luck)
		p.add_child(p.look)
	if what == "ghost":
		p.state = "drift"
		p.collision_mask = 0
		p.collision_layer = 0
	elif what == "pumpkin":
		p.state = "walk"
	return p


func _ready() -> void:
	add_to_group("pests")
	_last_position = global_position


# --- What the spells ask of it ---

func can_act() -> bool:
	return game.round_active


## Whether anything can hit it now.
func solid() -> bool:
	match kind:
		"ghost": return state in ["wind", "dash", "tired"]
		"boss": return game.hunt.hunter != null and game.hunt.hunter._doing not in ["rise", "sink", "emerge", "leave"]
	return true


func body_size() -> float:
	return 1.0


func chest_position() -> Vector3:
	if kind == "boss" and game.hunt.hunter:
		return game.hunt.hunter.chest()
	return global_position + Vector3.UP * KINDS[kind].tall * 0.5


func crown() -> float:
	return chest_position().y + KINDS[kind].tall * 0.5


func girth() -> float:
	return KINDS[kind].wide


func distance_to_segment(a: Vector3, b: Vector3) -> float:
	var wide: float = KINDS[kind].wide
	var pts := Geometry3D.get_closest_points_between_segments(a, b, global_position + Vector3.UP * minf(wide, 0.4), global_position + Vector3.UP * (KINDS[kind].tall - wide * 0.6))
	return pts[0].distance_to(pts[1]) - wide


func is_airborne() -> bool:
	return kind == "ghost" or super() if kind != "boss" else false


func hand_position() -> Vector3:
	return chest_position()


func push(force: Vector3) -> void:
	match kind:
		"boss": pass  # see Hunt.server_struck
		"pumpkin": super(force * 0.45)
		_: super(force)


func jump_to(where: Vector3) -> void:
	super(where)
	collision_mask = 0 if kind == "ghost" else 1
	_pass_through = 0
	if kind == "boss" and game.hunt.hunter:
		game.hunt.hunter.global_position = where


func armoured() -> bool:
	return kind == "pumpkin" and health > full * 0.5


## What is left of a hit.
func bears(amount: float, blast: bool) -> float:
	if kind == "pumpkin" and blast:
		return amount * BLAST
	return amount * DENT if armoured() else amount


func act(what: String) -> void:
	state = what
	if look:
		look.act(what)
	if kind == "ghost":
		if look:
			look.solid = solid()
		collision_layer = 2 if solid() else 0


# --- Every frame ---

func _process(delta: float) -> void:
	if look:
		look.hurt = 1.0 - health / full
		look.move(delta, (_motion * Vector3(1, 0, 1)).length())
		_moan -= delta
		if kind == "ghost" and _moan <= 0.0:
			_moan = randf_range(4.0, 9.0)
			game.sounds.play_at("moan", chest_position(), -9.0)


func _physics_process(delta: float) -> void:
	if kind == "boss":
		if game.hunt.hunter:
			global_position = game.hunt.hunter.global_position
			rotation.y = game.hunt.hunter.rotation.y
		return
	if multiplayer.is_server():
		if game.round_active:
			_think(delta)
	else:
		_follow(delta)
	var measured := (global_position - _last_position) / delta
	_last_position = global_position
	if measured.length() < 20.0:
		_motion = measured


## A pose from the server.
func seen_at(frame: int, where: Vector3, yaw: float) -> void:
	if Time.get_ticks_msec() < _ignore_pose_until:
		return
	_trail.add(frame, where, yaw)


# --- What it wants (server only) ---

func _think(delta: float) -> void:
	_left -= delta
	match kind:
		"imp": _scamper(delta)
		"pumpkin": _trundle(delta)
		"ghost": _haunt(delta)


## The nearest mage it can see, or null.
func _prey() -> Player:
	var best: Player = null
	for foe in game.foes_of(peer_id):
		if foe.cloak_time <= 0.0 and (best == null or foe.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = foe
	return best


func _flat_to(where: Vector3) -> Vector3:
	return (where - global_position) * Vector3(1, 0, 1)


func _face(way: Vector3, delta: float, rate := 9.0) -> void:
	if way.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(1.0, rate * delta))


func _go(way: Vector3, speed: float, delta: float) -> void:
	speed *= (0.45 if slow_time > 0.0 else 1.0) * (0.0 if root_time > 0.0 else 1.0)
	for other: Player in game.players.values():  # not all on one spot
		if other is Pest and other != self and other.kind != "ghost":
			var gap := (global_position - other.global_position) * Vector3(1, 0, 1)
			var room: float = KINDS[kind].wide + KINDS[other.kind].wide + 0.15
			if gap.length() < room and gap.length() > 0.01:
				way += gap.normalized() * (1.0 - gap.length() / room) * 1.2
	velocity.x = way.x * speed + _shove.x
	velocity.z = way.z * speed + _shove.z
	velocity.y -= GRAVITY * delta
	_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 4.0))
	move_and_slide()
	_stay()


## The forest is theirs too, but not all of it.
func _stay() -> void:
	var flat := Vector2(global_position.x, global_position.z).limit_length(NightGarden.DOOR_FAR + 2.0)
	global_position = Vector3(flat.x, clampf(global_position.y, 0.0, 40.0), flat.y)


## Imps want your coins. With those in the bag they run for the trees; the others scratch at the pot.
func _scamper(delta: float) -> void:
	var speed: float = KINDS.imp.speed
	if state == "grab":
		_go(Vector3.ZERO, 0.0, delta)
		if _left <= 0.0:
			_snatch()
		return
	if state == "flee":
		var door := _aim
		_face(velocity, delta)
		_go(_walk_to(door, delta), speed * 1.12, delta)
		if _flat_to(door).length() < 1.3:
			game.crew.server_escape(self)
		return
	var prey := _prey() if _greedy else null
	if prey:
		var gap := _flat_to(prey.global_position)
		_face(gap, delta)
		if gap.length() < 1.2 and absf(prey.global_position.y - global_position.y) < 1.4:
			victim = prey.peer_id
			_left = GRAB.wind
			game.crew.server_act(self, "grab")
			return
		if state != "run":
			game.crew.server_act(self, "run")
		if gap.length() < 25.0 and absf(prey.global_position.y - global_position.y) < 3.0:
			_go(_walk_to(prey.global_position, delta), speed, delta)
			return
	if _flat_to(Vector3.ZERO).length() > POT_REACH - 0.3:
		_face(velocity, delta)
		_go(_walk_to(Vector3.ZERO, delta), speed, delta)
		if state != "run":
			game.crew.server_act(self, "run")
		return
	_face(_flat_to(Vector3.ZERO), delta)
	_go(Vector3.ZERO, 0.0, delta)
	if state != "scratch":
		_left = SCRATCH.every
		game.crew.server_act(self, "scratch")
	elif _left <= 0.0:
		_left = SCRATCH.every
		game.crew.server_harm(SCRATCH.harm, chest_position())


func _snatch() -> void:
	var prey: Player = game.players.get(victim)
	_greedy = false  # one try is enough
	if prey and not prey.down and _flat_to(prey.global_position).length() < GRAB.reach and absf(prey.global_position.y - global_position.y) < 1.4:
		game.crew.server_act(self, "run")  # first, or it would not bolt
		game._server_damage(prey, GRAB.damage, false, self)
		game.crew.server_rob(self, prey)
	else:
		game.crew.server_act(self, "run")


## It has the coins: off to the nearest way out.
func bolt() -> void:
	for door in (game.arena as NightGarden).doors:
		if _aim == Vector3.ZERO or _flat_to(door).length() < _flat_to(_aim).length():
			_aim = door
	game.crew.server_act(self, "flee")


## Pumpkins want the pot, and do not walk round you.
func _trundle(delta: float) -> void:
	if state == "slam":
		_go(Vector3.ZERO, 0.0, delta)
		if not _struck and _left <= SLAM.rest:
			_struck = true
			_flatten()
		elif _left <= 0.0:
			game.crew.server_act(self, "walk")
		return
	var pot := _flat_to(Vector3.ZERO)
	var there := pot.length() < POT_REACH + 0.25
	var prey := _prey()
	var close := prey != null and _flat_to(prey.global_position).length() < 1.75 and absf(prey.global_position.y - global_position.y) < 1.2
	if (there or close) and root_time <= 0.0:
		_face(_flat_to(prey.global_position) if close else pot, 1.0, 1.0)
		_left = SLAM.wind + SLAM.rest * randf_range(0.9, 1.3)
		_struck = false
		_go(Vector3.ZERO, 0.0, delta)
		game.crew.server_act(self, "slam")
		return
	var way := _walk_to(Vector3.ZERO, delta)
	velocity.y = minf(velocity.y, 0.0)  # it does not hop
	_face(way, delta, 4.0)
	_go(way, KINDS.pumpkin.speed, delta)


func _flatten() -> void:
	game.crew.show_slam.rpc(global_position - global_basis.z * 0.7)
	if _flat_to(Vector3.ZERO).length() < POT_REACH + 0.5:
		game.crew.server_harm(SLAM.harm, chest_position())
	for foe in game.foes_of(peer_id):
		var gap := _flat_to(foe.global_position)
		if gap.length() < SLAM.reach and absf(foe.global_position.y - global_position.y) < 1.0:
			if foe.armor_time <= 0.0:
				game._push.rpc(foe.peer_id, gap.normalized() * SLAM.knock + Vector3.UP * 3.0)
			game._server_damage(foe, SLAM.damage, false, self)


## Ghosts circle you, and are only really there when they come for you.
func _haunt(delta: float) -> void:
	var prey := _prey()
	var goal := prey.global_position if prey else Vector3.ZERO
	var gap := _flat_to(goal)
	match state:
		"wind":
			_face(gap, delta, 7.0)
			if _left > 0.2 or _aim == Vector3.ZERO:
				_aim = gap.normalized() if gap.length() > 0.1 else -global_basis.z
			_float(Vector3.ZERO, goal.y, delta)
			if _left <= 0.0:
				_left = DASH.lasts
				_struck = false
				game.crew.server_act(self, "dash")
		"dash":
			var from := chest_position()
			_float(_aim * DASH.speed * (0.45 if slow_time > 0.0 else 1.0), goal.y, delta)
			if not _struck:
				_rake(from)
			if _left <= 0.0:
				_left = DASH.rest
				game.crew.server_act(self, "tired")
		"tired":
			_float(Vector3.ZERO, goal.y, delta)
			if _left <= 0.0:
				_left = randf_range(1.6, 3.2)
				_turn = -_turn
				_aim = Vector3.ZERO
				game.crew.server_act(self, "drift")
		_:
			_face(gap, delta)
			var ring := 4.6 if prey else 3.6
			var way := gap.normalized() * clampf(gap.length() - ring, -1.0, 1.0) + gap.normalized().cross(Vector3.UP) * _turn * 0.6
			_float(way * KINDS.ghost.speed * (1.35 if gap.length() > 9.0 else 1.0), goal.y, delta)
			if _left <= 0.0 and gap.length() < 6.5:
				_left = DASH.wind
				game.crew.server_act(self, "wind")


## Whatever the dash goes through: a mage, or else the pot.
func _rake(from: Vector3) -> void:
	for foe in game.foes_of(peer_id):
		if foe.distance_to_segment(from, chest_position()) < 0.55:
			_struck = true
			if foe.armor_time <= 0.0:
				game._push.rpc(foe.peer_id, _aim * 6.0 + Vector3.UP * 2.0)
			game._server_damage(foe, DASH.damage, false, self)
			return
	if game.foes_of(peer_id).is_empty() and _flat_to(Vector3.ZERO).length() < 1.6:
		_struck = true
		game.crew.server_harm(DASH.harm, chest_position())


## Through trees and walls.
func _float(way: Vector3, height: float, delta: float) -> void:
	if root_time > 0.0:
		way = Vector3.ZERO
	global_position += (way + _shove) * Vector3(1, 0, 1) * delta
	global_position.y = lerpf(global_position.y, height, minf(1.0, delta * 2.5))
	_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 4.0))
	_stay()
