class_name Hunt
extends Node
## The Witching Hour. When a duel goes on for too long without anyone falling, the light goes red, a bell tolls, and
## something comes that cannot be killed, a different thing in every arena. It is after whoever has done the least harm, or whoever was hit last.
## The server moves it and decides who it catches; everyone sees it. The bodies are in hunter.gd and its friends.

const AFTER := 90.0  # seconds without a death
const WARNING := 10.0  # from the first toll of the bell until it is there
const HURT := 34.0
const KNOCK := 13.0
const REACH := 1.7
const SLOWEST := 3.6
const FASTEST := 7.3
const TEMPER := 0.045  # how much faster it gets, every second
const GRUDGE := 5.0  # how long it goes after a mage who was just hit
const LEAP_TIME := 0.95
const CHARGE := {"speed": 13.0, "lasts": 0.95, "every": 7.0, "wind": 0.85}
const SHOT := {"every": 4.0, "wind": 0.95, "aims": 0.4}
const POUNCE := {"every": 5.5, "wind": 0.7}
const SINK := {"every": 8.0, "down": 0.8, "up": 0.8, "behind": 2.5}
const BREATH := {"every": 6.0, "wind": 0.85, "lasts": 1.1, "reach": 7.5, "wide": 0.86, "damage": 14.0, "slow": 2.5}
const ROAR := {"every": 7.0, "wind": 0.9, "lasts": 1.0, "reach": 11.0, "damage": 16.0, "knock": 9.0}  # a ring over the ground: jump
## Run from it for too long and it throws something. Every shot: when, how much of your running it reckons with, and how
## far it goes to the side, in degrees. Turn round, and it flies past.
const PATIENCE := 5.0
const DRAW := 0.85
const RANGED := {
	"bouncer": {"shot": "clipboard", "volley": [[0.0, 1.0, 0.0]]},
	"gunslinger": {"shot": "fan", "volley": [[0.0, 0.0, 0.0], [0.3, 0.5, 0.0], [0.6, 1.0, 0.0]]},
	"shade": {"shot": "shadow_hand", "volley": [[0.0, 0.0, 32.0], [0.25, 0.0, -32.0]]},
	"wolf": {"shot": "splinter", "volley": [[0.0, 0.6, -18.0], [0.0, 0.6, -9.0], [0.0, 0.6, 0.0], [0.0, 0.6, 9.0], [0.0, 0.6, 18.0]]},
	"wraith": {"shot": "icicle", "volley": [[0.0, 0.3, 0.0], [0.3, 0.7, 0.0], [0.6, 1.0, 0.0]]},
	"lion": {"shot": "cinder", "volley": [[0.0, 1.0, 0.0]]},
}
const RED := Color(1.0, 0.16, 0.1)

var game: Game
var after := AFTER  # --hunt-after= changes it, for trying things out
var hunter: Hunter
var quarry := 0  # who it is after
var time := 0.0  # since the round began, or somebody last fell; server only
var warned := false
var called := false  # the Night Shift asked for it, so it comes before its time; server only
var dealt := {}  # who -> the harm they did this round

var _door := Vector3.ZERO
var _state := ""
var _left := 0.0  # of this state, in seconds
var _temper := 0.0
var _shove := Vector3.ZERO
var _slowed := 0.0
var _grudge := 0
var _grudge_left := 0.0
var _seen := Vector3.ZERO
var _path := PackedVector3Array()
var _path_age := 0.0
var _corner := 0  # the next point of the path
var _lost := 0.0  # how long it has not been able to walk to them
var _was := Vector3.ZERO
var _next_trick := 0.0
var _next_gust := 0.0
var _chase := 0.0  # how long they have kept out of its reach
var _thrown := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _aim := Vector3.ZERO
var _caught := {}  # who this charge already ran over
var _trail := PoseTrail.new()
var _dark := 0.0  # what the omens have done to the light, from 0 to 1
var _dim: Dictionary = {}  # how the light was
var _next_beat := 0.0
var _smoke: CPUParticles3D
var _bell: AudioStreamPlayer


## Back to an ordinary evening.
func clear() -> void:
	time = 0.0
	warned = false
	called = false
	if game.arena:
		game.arena.witching(false, _door)
	quarry = 0
	dealt.clear()
	if is_instance_valid(_bell):  # it does not follow you home
		var fade := _bell.create_tween()
		fade.tween_property(_bell, "volume_db", -60.0, 0.8)
		fade.tween_callback(_bell.queue_free)
	_bell = null
	_state = ""
	_grudge_left = 0.0
	_trail.clear()
	if is_instance_valid(hunter):
		hunter.queue_free()
	hunter = null
	if is_instance_valid(_smoke):
		_smoke.queue_free()
	_smoke = null


## The round is over: it has what it came for.
func over() -> void:
	if is_instance_valid(hunter):
		hunter.leave()
		game.sounds.play_at("cloak", hunter.global_position + Vector3.UP, -3.0)
	hunter = null
	clear()


# --- Rules (server only) ---

func _physics_process(delta: float) -> void:
	if hunter and not multiplayer.is_server():
		var pose := _trail.play(delta)
		if pose:
			hunter.go_to(pose.where, pose.yaw, delta)
		return
	if game.players.is_empty() or not multiplayer.is_server() or not game.round_active or game.in_lair or game.training or game.arena.hunter == "" or game.crew.on and not called:
		return
	time += delta
	if not warned and time >= after:
		_omens.rpc(_pick_door())
	elif warned and hunter == null and time >= after + WARNING:
		_come.rpc(game.arena.hunter, _start())
		_begin()
	elif hunter:
		_hunt(delta)
		if hunter:
			for id: int in game.listeners():
				_sync.rpc_id(id, Engine.get_physics_frames(), hunter.global_position, hunter.rotation.y, quarry)


## At night it comes when it is called, and it is this one.
func server_call(kind: String) -> void:
	game.arena.hunter = kind
	called = true
	time = after


## Somebody fell, and at least two are left. If it is not on its way yet, they get their time back.
func server_death() -> void:
	if not warned:
		time = 0.0


## Every bit of harm counts for the one who did it, and draws it to the one who took it.
func server_note(by: int, target: int, amount: float) -> void:
	dealt[by] = dealt.get(by, 0.0) + amount
	_grudge = target
	_grudge_left = GRUDGE


## The door furthest from everybody.
func _pick_door() -> Vector3:
	var best: Vector3 = game.arena.hunter_doors[0]
	var most := -1.0
	for door in game.arena.hunter_doors:
		var near := INF
		for p in game.foes_of(0):
			near = minf(near, p.global_position.distance_to(door))
		if near > most:
			most = near
			best = door
	return best


## The bouncer comes over the Wall, the wolf out of the trees and the lion through a gate; the others are simply there.
func _start() -> Vector3:
	var out := signf(_door.z)
	match game.arena.hunter:
		"bouncer": return _door + Vector3(0, 7.0, out * 9.0)
		"wolf": return _door + Vector3(0, 1.0, out * 8.0)
		"lion": return _door + Vector3(0, 0, out * 4.0)
	return _door


func _begin() -> void:
	_temper = 0.0
	_slowed = 0.0
	_shove = Vector3.ZERO
	_lost = 0.0
	_path_age = 0.0
	_next_trick = 4.0
	_chase = 0.0
	quarry = 0
	_choose()
	if hunter.kind in ["bouncer", "wolf"]:
		_leap(_start(), _door)
	elif hunter.kind == "lion":
		_from = _start()
		hunter.rotation.y = 0.0 if _door.z > 0.0 else PI
		_enter("emerge", 1.6)
	else:
		_enter("rise", 1.8)


func _enter(state: String, seconds: float) -> void:
	_state = state
	_left = seconds
	_act.rpc(state)


func _hunt(delta: float) -> void:
	_temper += TEMPER * delta
	_slowed = maxf(0.0, _slowed - delta)
	_grudge_left -= delta
	_next_trick -= delta
	_next_gust -= delta
	_left -= delta
	_choose()
	match _state:
		"leap":
			var part := clampf(1.0 - _left / LEAP_TIME, 0.0, 1.0)
			var top := maxf(2.5, _to.y - _from.y + 2.0) if _from.y - _to.y < 4.0 else 1.0
			hunter.global_position = _from.lerp(_to, part) + Vector3.UP * top * 4.0 * part * (1.0 - part)
			if part >= 1.0:
				_land()
		"charge":
			_run_them_down(delta)
		"wind":
			_turn_to(_seen, delta, 9.0)
			if _left <= 0.0:
				_aim = (_seen - hunter.global_position) * Vector3(1, 0, 1)
				_aim = _aim.normalized() if _aim.length() > 0.1 else -hunter.global_basis.z
				_caught.clear()
				_enter("charge", CHARGE.lasts)
		"aim":
			_turn_to(_seen, delta, 7.0)
			if _left > SHOT.aims:  # after this it no longer follows you: step aside
				_aim = _seen + Vector3.UP * 0.9
			elif _left <= 0.0:
				_enter("shoot", 0.5)
				game.server_shoot(0, "slug", hunter.muzzle(), _aim, 1.0)
		"draw":
			_turn_to(_seen, delta, 8.0)
			if _left <= 0.0:
				_thrown = 0
				_enter("throw", RANGED[hunter.kind].volley[-1][0] + 0.45)
		"throw":
			_turn_to(_seen, delta, 5.0)
			_throw()
			if _left <= 0.0:
				_enter("walk", 0.0)
		"swing":
			_turn_to(_seen, delta, 6.0)
			if _left <= 0.0:
				_strike()
		"emerge":
			hunter.global_position = _from.lerp(_door, clampf(1.0 - _left / 1.6, 0.0, 1.0))
			if _left <= 0.0:
				_enter("walk", 0.0)
		"crouch":
			_turn_to(_seen, delta, 9.0)
			if _left <= 0.0:
				_leap(hunter.global_position, game.arena.confine(_seen))
		"sink":
			if _left <= 0.0:
				_surface()
		"inhale":
			_turn_to(_seen, delta, 6.0)
			if _left <= 0.0:
				_caught.clear()
				_enter("breath", BREATH.lasts)
		"breath":
			_turn_to(_seen, delta, 0.9)  # slowly: you can run round it
			_freeze()
		"rear":
			_turn_to(_seen, delta, 6.0)
			if _left <= 0.0:
				_caught.clear()
				_enter("roar", ROAR.lasts)
		"roar":
			_shake_the_ground()
		"", "walk":
			_walk(delta)
		_:  # rising, dazed, or pleased with itself
			if _left <= 0.0:
				_enter("walk", 0.0)
	if hunter and _state not in ["leap", "rise", "emerge"]:
		_settle(delta)


## Who has earned it? Whoever was hit a moment ago, or else the mage who does the least.
func _choose() -> void:
	var there := game.foes_of(0).filter(func(p: Player) -> bool: return p.cloak_time <= 0.0)
	var best: Player = null
	for p: Player in there:
		if _grudge_left > 0.0 and p.peer_id == _grudge:
			best = p
			break
		if best == null:
			best = p
			continue
		var gap: float = dealt.get(p.peer_id, 0.0) - dealt.get(best.peer_id, 0.0)
		if absf(gap) < 0.5:  # both as bad: it does not change its mind for a few steps
			if best.peer_id != quarry and (p.peer_id == quarry or p.global_position.distance_to(hunter.global_position) < best.global_position.distance_to(hunter.global_position)):
				best = p
		elif gap < 0.0:
			best = p
	if best:  # a cloaked mage is only remembered
		quarry = best.peer_id
		_seen = Vector3(best.global_position.x, best.ground_below() if best.is_airborne() else best.global_position.y, best.global_position.z)


func _walk(delta: float) -> void:
	var here := hunter.global_position
	var prey: Player = game.players.get(quarry)
	if prey == null:
		return
	var gap := _seen - here
	var flat := gap * Vector3(1, 0, 1)
	var sees: bool = prey.cloak_time <= 0.0 and game._open_between(here + Vector3.UP * 1.4, prey.chest_position())
	if flat.length() < REACH and absf(gap.y) < 1.5:
		if sees:
			_enter("swing", 0.32)
		return
	_chase += delta
	if _chase > PATIENCE and sees and flat.length() > 3.5:
		_chase = 0.0
		_next_trick = maxf(_next_trick, 2.5)
		_enter("draw", DRAW)
		return
	if _next_trick <= 0.0 and hunter.kind == "shade" and prey.cloak_time <= 0.0 and flat.length() > 5.0:  # a shadow needs no line of sight
		_next_trick = SINK.every
		_enter("sink", SINK.down)
		return
	if _next_trick <= 0.0 and sees:
		if hunter.kind == "wolf" and flat.length() > 4.5 and flat.length() < 11.0:
			_next_trick = POUNCE.every
			_enter("crouch", POUNCE.wind)
			return
		if hunter.kind == "wraith" and flat.length() > 2.5 and flat.length() < 6.5 and absf(gap.y) < 2.0:
			_next_trick = BREATH.every
			_enter("inhale", BREATH.wind)
			return
		if hunter.kind == "lion" and flat.length() > 2.5 and flat.length() < 9.0 and absf(gap.y) < 1.0:
			_next_trick = ROAR.every
			_enter("rear", ROAR.wind)
			return
		if hunter.kind == "bouncer" and flat.length() > 4.0 and flat.length() < 13.0 and absf(gap.y) < 0.8:
			_next_trick = CHARGE.every
			_enter("wind", CHARGE.wind)
			return
		if hunter.kind == "gunslinger" and flat.length() > 4.5:
			_next_trick = SHOT.every
			_aim = prey.chest_position()
			_enter("aim", SHOT.wind)
			return
	_path_age -= delta
	if _path_age <= 0.0:
		_path_age = 0.2
		_path = NavigationServer3D.map_get_path(hunter.get_world_3d().navigation_map, here, _seen, true)
		_corner = 1
		var there := not _path.is_empty() and (_path[-1] - _seen).length() < 1.8 and (_path[0] - here).length() < 1.8
		_lost = 0.0 if there and here.distance_to(_was) > 0.12 else _lost + 0.2
		_was = here
	if game.crew.boss and game.crew.boss.root_time > 0.0:  # in the jaws of a Snapjaw
		return
	if _lost > 2.2:  # up on a roof, or behind something? Then the other way
		_lost = 0.0
		_leap(here, game.arena.confine(_seen))
		return
	while _corner < _path.size() and Vector2(_path[_corner].x - here.x, _path[_corner].z - here.z).length() < 0.3:
		_corner += 1
	var step := _path[_corner] if _corner < _path.size() else _seen
	_turn_to(step, delta, 7.0)
	var speed := minf(FASTEST if not game.crew.on else 5.7, SLOWEST + _temper) * (0.4 if _slowed > 0.0 else 1.0)
	_go((step - here) * Vector3(1, 0, 1), speed * delta)
	_break_ice()


func _go(way: Vector3, far: float) -> void:
	hunter.global_position += way.limit_length(1.0).normalized() * minf(far, way.length())


## Stays on the ground, and slides when something hit it. Walls stop that.
func _settle(delta: float) -> void:
	var here := hunter.global_position
	if _shove.length() > 0.2:
		var to := here + _shove * delta
		if game._open_between(here + Vector3.UP, to + Vector3.UP + _shove.normalized() * 0.5):
			here = to
		_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 4.5))
	here = game.arena.confine(here)
	var down := PhysicsRayQueryParameters3D.create(here + Vector3.UP * 1.1, here + Vector3.DOWN * 40.0, 1)
	var ground := hunter.get_world_3d().direct_space_state.intersect_ray(down)
	if ground:
		here.y = maxf(ground.position.y, here.y - 9.0 * delta)
	hunter.global_position = here


func _turn_to(where: Vector3, delta: float, rate: float) -> void:
	var way := where - hunter.global_position
	if Vector2(way.x, way.z).length() > 0.05:
		hunter.rotation.y = lerp_angle(hunter.rotation.y, atan2(-way.x, -way.z), minf(1.0, rate * delta))


## What it does about somebody who keeps running.
func _throw() -> void:
	var plan: Dictionary = RANGED[hunter.kind]
	var prey: Player = game.players.get(quarry)
	var so_far: float = plan.volley[-1][0] + 0.45 - _left
	while prey and _thrown < plan.volley.size() and plan.volley[_thrown][0] <= so_far:
		var one: Array = plan.volley[_thrown]
		_thrown += 1
		var from := hunter.muzzle()
		var at := prey.chest_position() if prey.cloak_time <= 0.0 else _seen + Vector3.UP * 0.9
		var running := (prey._motion * Vector3(1, 0, 1)).limit_length(9.0)
		var flight := 0.0
		for i in 4:  # where the two meet: every guess is closer
			flight = from.distance_to(at + running * flight) / Items.shot(plan.shot).speed
		at += running * flight * one[1]
		if plan.shot == "cinder":  # at their feet, so it bursts there
			at.y -= 0.8
		game.server_shoot(0, plan.shot, from, from + (at - from).rotated(Vector3.UP, deg_to_rad(one[2])), 0.0)


func _strike() -> void:
	var centre := hunter.global_position
	_enter("gloat", 1.3)
	for p in game.foes_of(0):
		var gap := p.global_position - centre
		var flat := gap * Vector3(1, 0, 1)
		if flat.length() < REACH + 0.5 and absf(gap.y) < 1.7 and flat.normalized().dot(-hunter.global_basis.z) > 0.1:
			_catch(p, flat.normalized())
			if hunter == null:
				return


func _catch(p: Player, away: Vector3) -> void:
	_caught[p.peer_id] = true
	_chase = 0.0
	_show_catch.rpc(p.chest_position())
	if p.armor_time <= 0.0:
		game._push.rpc(p.peer_id, away * KNOCK + Vector3.UP * 4.5)
	if _grudge == p.peer_id:
		_grudge_left = 0.0
	game._server_damage(p, HURT)


func _leap(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	var way := to - from
	hunter.global_position = from
	hunter.rotation.y = atan2(-way.x, -way.z)
	_show_shadow.rpc(to)
	_enter("leap", LEAP_TIME)


func _land() -> void:
	hunter.global_position = _to
	_enter("land", 0.7)
	_show_thud.rpc(_to)
	for p in game.foes_of(0):
		var gap := p.global_position - _to
		if gap.length() < 2.3 and not p.is_airborne():
			_catch(p, (gap * Vector3(1, 0, 1)).normalized())
			if hunter == null:
				return


## The bouncer's trick. Into a wall is his problem.
func _run_them_down(delta: float) -> void:
	var here := hunter.global_position
	var to: Vector3 = here + _aim * CHARGE.speed * delta
	_break_ice()
	if not game._open_between(here + Vector3.UP * 0.9, to + Vector3.UP * 0.9 + _aim * 0.7) or game.arena.confine(to).distance_to(to) > 0.05:
		_show_thud.rpc(here + _aim * 0.7)
		_enter("dazed", 2.2)
		return
	hunter.global_position = to
	for p in game.foes_of(0):
		if not _caught.has(p.peer_id) and p.distance_to_segment(here + Vector3.UP * 0.7, to + Vector3.UP * 0.7) < 0.9:
			var side := _aim.cross(Vector3.UP) * signf(_aim.cross(Vector3.UP).dot(p.global_position - here))
			_catch(p, (_aim + side * 0.5).normalized())
			if hunter == null:
				return
	if _left <= 0.0:
		_enter("gloat", 0.8)


## The shadow's trick: it comes up behind you.
func _surface() -> void:
	var prey: Player = game.players.get(quarry)
	if prey and not prey.down:
		for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.6]:
			var way := prey.global_basis.z.rotated(Vector3.UP, turn) * Vector3(1, 0, 1)
			var spot := game.arena.confine(_seen + way.normalized() * SINK.behind)
			if spot.distance_to(_seen) < 1.6 or not game._open_between(_seen + Vector3.UP, spot + Vector3.UP):
				continue
			var down := PhysicsRayQueryParameters3D.create(spot + Vector3.UP, spot + Vector3.DOWN * 1.2, 1)
			if hunter.get_world_3d().direct_space_state.intersect_ray(down).is_empty():
				continue
			hunter.global_position = spot
			break
	_turn_to(_seen, 1.0, 1.0)
	_lost = 0.0
	_enter("surface", SINK.up)


## The wraith's trick: whoever is in front of it gets cold.
func _freeze() -> void:
	var mouth := hunter.global_position + Vector3.UP * 1.4
	for p in game.foes_of(0):
		var gap := (p.global_position - hunter.global_position) * Vector3(1, 0, 1)
		if _caught.has(p.peer_id) or gap.length() > BREATH.reach or absf(p.global_position.y - hunter.global_position.y) > 2.0 \
				or gap.normalized().dot(-hunter.global_basis.z) < BREATH.wide or not game._open_between(mouth, p.chest_position()):
			continue
		_caught[p.peer_id] = true
		if p.armor_time <= 0.0:
			p.slow_time = maxf(p.slow_time, BREATH.slow)
		game._server_damage(p, BREATH.damage)
		if hunter == null:
			return
	if _left <= 0.0:
		_enter("walk", 0.0)


## The lion's trick: a ring that runs over the sand. Jump over it, or stand behind something.
func _shake_the_ground() -> void:
	var ring: float = ROAR.reach * clampf(1.0 - _left / ROAR.lasts, 0.0, 1.0)
	for p in game.foes_of(0):
		var gap := p.global_position - hunter.global_position
		var flat := gap * Vector3(1, 0, 1)
		if _caught.has(p.peer_id) or absf(flat.length() - ring) > 0.6 or absf(gap.y) > 1.2 or p.is_airborne() \
				or not game._open_between(hunter.global_position + Vector3.UP * 0.7, p.global_position + Vector3.UP * 0.7):
			continue
		_caught[p.peer_id] = true
		if p.armor_time <= 0.0:
			game._push.rpc(p.peer_id, flat.normalized() * ROAR.knock + Vector3.UP * 4.0)
		game._server_damage(p, ROAR.damage)
		if hunter == null:
			return
	if _left <= 0.0:
		_enter("walk", 0.0)


## An ice wall holds it up for as long as it takes to break one.
func _break_ice() -> void:
	var here := hunter.global_position + Vector3.UP * 0.9
	var hit := hunter.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(here, here - hunter.global_basis.z * 1.1, 1))
	if hit and hit.collider.has_meta("zone"):
		game.server_remove_zone(hit.collider.get_meta("zone"))
		_show_thud.rpc(hit.position)
		_enter("gloat", 1.1)


## A shot on this stretch runs into it.
func in_the_way(from: Vector3, to: Vector3, size: float, by: int) -> bool:
	return not game.crew.on and _touches(from, to, size, by)  # at night a Pest stands in for it


func _touches(from: Vector3, to: Vector3, size: float, by: int) -> bool:
	return hunter != null and by != 0 and _state not in ["rise", "sink"] and _gap(from, to) < size


func _gap(from: Vector3, to: Vector3) -> float:
	var feet := hunter.global_position
	var close := Geometry3D.get_closest_points_between_segments(from, to, feet + Vector3.UP * 0.4, feet + Vector3.UP * 2.1)
	return close[0].distance_to(close[1]) - 0.55


## Spells do not hurt it, but they do push it back.
func server_struck(from: Vector3, to: Vector3, reach: float, by: int, spell: String) -> void:
	if not _touches(from, to, reach, by) or not game._open_between(from + Vector3.UP * 0.1, hunter.chest()):
		return
	var data: Dictionary = Items.shot(spell)
	_slowed = maxf(_slowed, 0.5 + data.get("slow", 0.0) * 0.5)
	if spell == "fire_ring":  # it only wades through
		return
	server_shove(hunter.global_position - from, clampf(data.get("damage", 10.0) * 0.45, 4.5, 12.0))
	_flinch.rpc()


func server_shove(away: Vector3, force: float) -> void:
	if _state in ["leap", "rise", "sink", "emerge"]:
		return
	away.y = 0.0
	_shove = (away.normalized() if away.length() > 0.01 else hunter.global_basis.z) * force * (0.4 if _state == "charge" else 1.0)


func server_gust(from: Vector3, reach: float, force: float) -> void:
	if hunter and _next_gust <= 0.0 and hunter.global_position.distance_to(from) < reach:
		_next_gust = Game.GUST_EVERY
		server_shove(hunter.global_position - from, force * 0.6)


## For bots: how close it is while it is after them, or INF.
func danger(p: Player) -> float:
	return hunter.global_position.distance_to(p.global_position) if hunter and quarry == p.peer_id else INF


# --- What everyone sees and hears ---

@rpc("authority", "call_local", "reliable")
func _omens(door: Vector3) -> void:
	warned = true
	_door = door
	game.arena.witching(true, door)
	for i in 3:
		var bell := create_tween()
		bell.tween_interval(0.1 + i * 3.0)
		bell.tween_callback(func() -> void:
			if warned:
				_bell = game.sounds.play("toll", -2.0))
	_smoke = Hunter.seep()
	game.effects.add_child(_smoke)
	_smoke.global_position = door + Vector3.UP * 0.1


@rpc("authority", "call_local", "reliable")
func _come(kind: String, where: Vector3) -> void:
	hunter = Hunter.make(kind)
	hunter.game = game
	game.effects.add_child(hunter)
	hunter.global_position = where
	_trail.clear()
	if is_instance_valid(_smoke):
		_smoke.emitting = false
	game.sounds.play_at(hunter.voice, where + Vector3.UP, 4.0)


@rpc("authority", "call_remote", "unreliable")
func _sync(frame: int, where: Vector3, yaw: float, after_whom: int) -> void:
	if hunter:
		_trail.add(frame, where, yaw)
		quarry = after_whom


@rpc("authority", "call_local", "reliable")
func _act(what: String) -> void:
	if hunter:
		hunter.act(what)


@rpc("authority", "call_local", "reliable")
func _flinch() -> void:
	if hunter:
		hunter.flinch()


@rpc("authority", "call_local", "reliable")
func _show_catch(where: Vector3) -> void:
	Effects.burst(game.effects, where, RED, 1.1)
	game.sounds.play_at("critical_hit", where)


@rpc("authority", "call_local", "reliable")
func _show_thud(where: Vector3) -> void:
	Effects.shockwave(game.effects, where, Color(0.55, 0.42, 0.4), 2.6)
	SpellLooks.erupt(game.effects, where, 1.0)
	game.sounds.play_at("hit_boulder", where, 2.0)


## Where it is about to come down.
@rpc("authority", "call_local", "reliable")
func _show_shadow(where: Vector3) -> void:
	var spot := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.1
	disc.bottom_radius = 2.1
	disc.height = 0.03
	spot.mesh = disc
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(0.12, 0.0, 0.0, 0.75)
	spot.material_override = ink
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(spot)
	spot.global_position = where + Vector3.UP * 0.04
	spot.scale = Vector3(0.2, 1, 0.2)
	var tween := spot.create_tween()
	tween.tween_property(spot, "scale", Vector3.ONE, LEAP_TIME)
	tween.tween_callback(spot.queue_free)


func _process(delta: float) -> void:
	var want := 1.0 if warned else 0.0
	if _dim and _dim.arena != game.arena:  # we left while it was dark
		_dim = {}
		_dark = 0.0
		game.sounds.hush(0.0)
	if _dark != want:
		if _dim.is_empty():
			_remember()
		_dark = move_toward(_dark, want, delta / (WARNING * 0.8 if warned else 1.2))
		_darken()
	_beat(delta)


## Your own heart, when it is after you.
func _beat(delta: float) -> void:
	_next_beat -= delta
	var me := game.local_player()
	if hunter == null or me == null or me.down or quarry != me.peer_id or _next_beat > 0.0:
		return
	var near := 1.0 - clampf((me.global_position.distance_to(hunter.global_position) - 2.0) / 18.0, 0.0, 1.0)
	_next_beat = lerpf(1.25, 0.5, near)
	game.sounds.play("heart", lerpf(-15.0, 0.0, near))


func _remember() -> void:
	var world: WorldEnvironment = game.arena.get_node("Environment")
	world.environment = world.environment.duplicate(true)  # or the next visit to this place would begin in the dark
	var air := world.environment
	_dim = {"arena": game.arena, "air": air, "fog": air.fog_light_color, "density": air.fog_density, "ambient": air.ambient_light_energy, "sun": game.arena.get_node("Moon"), "lamps": [], "step": -1}
	_dim.sun_color = _dim.sun.light_color
	_dim.sun_energy = _dim.sun.light_energy
	if air.sky and air.sky.sky_material is ProceduralSkyMaterial:
		var sky: ProceduralSkyMaterial = air.sky.sky_material
		_dim.sky = sky
		_dim.top = sky.sky_top_color
		_dim.horizon = sky.sky_horizon_color
		_dim.under = sky.ground_horizon_color
		_dim.bottom = sky.ground_bottom_color
	for lamp: OmniLight3D in game.arena.find_children("*", "OmniLight3D", true, false):
		_dim.lamps.append([lamp, lamp.light_energy])
	_dim.moons = game.arena.moons.map(func(m: StandardMaterial3D) -> Array: return [m, m.albedo_color, m.emission])


## The moon goes red and the lamps gutter: slow dips, never a flash.
func _darken() -> void:
	var air: Environment = _dim.air
	air.fog_light_color = _dim.fog.lerp(Color(0.32, 0.03, 0.04), _dark * 0.85)
	air.fog_density = _dim.density * (1.0 + 0.35 * _dark)
	air.ambient_light_energy = _dim.ambient * (1.0 - 0.12 * _dark)
	_dim.sun.light_color = _dim.sun_color.lerp(Color(1.0, 0.2, 0.14), _dark * 0.9)
	_dim.sun.light_energy = _dim.sun_energy * (1.0 + 0.15 * _dark)
	for i in _dim.lamps.size():
		var dip := _dark * (0.35 + 0.3 * sin(_dark * 30.0 + i * 2.1) * (1.0 - _dark))
		_dim.lamps[i][0].light_energy = _dim.lamps[i][1] * (1.0 - dip)
	for moon: Array in _dim.moons:
		moon[0].albedo_color = moon[1].lerp(Color(0.8, 0.08, 0.05), _dark)
		moon[0].emission = moon[2].lerp(Color(0.8, 0.08, 0.05), _dark)
	var step := roundi(_dark * 10.0)  # the sky costs more, so only now and then
	if _dim.has("sky") and step != _dim.step:
		_dim.step = step
		_dim.sky.sky_top_color = _dim.top.lerp(Color(0.07, 0.005, 0.02), step / 10.0 * 0.9)
		_dim.sky.sky_horizon_color = _dim.horizon.lerp(Color(0.42, 0.04, 0.04), step / 10.0 * 0.85)
		_dim.sky.ground_horizon_color = _dim.under.lerp(Color(0.2, 0.02, 0.03), step / 10.0 * 0.85)
		_dim.sky.ground_bottom_color = _dim.bottom.lerp(Color(0.05, 0.005, 0.01), step / 10.0 * 0.85)
	game.sounds.hush(_dark)
