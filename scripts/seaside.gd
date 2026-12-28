class_name Seaside
extends LairPlace
## The sea: how it sounds, what swims past far out, the rowing boat, and the fight on the skerry it takes you to. Nobody
## dies there: whoever has had enough is washed up on the beach. The host decides what it does; everyone moves it.

const ROCK := LairCliffs.SKERRY
const WIDE := LairCliffs.SKERRY_WIDE
const TRIP := 9.0
const AWAY := LairCliffs.ROWBOAT
const ASHORE := Vector3(6.0, 0.4, -106.5)
const HEALTH := 230.0
const EACH_MORE := 120.0
const PRIZE := 25
const RIM := WIDE + 3.6  # where it comes up
const SLAM := {"wind": 1.25, "lies": 2.3, "long": 15.0, "wide": 1.5, "damage": 26.0}
const SPIT := {"wait": 1.2, "between": 0.75, "size": 1.75, "damage": 16.0}
const SWELL := {"wind": 1.5, "speed": 7.5, "high": 0.8, "damage": 14.0, "knock": 12.0}

var afloat := {"at": 0, "going": -1.0, "riders": []}  # 0 is the jetty, 1 the rock; going: how long under way
var health := 0.0
var full := 1.0
var up := false  # whether it is there

var serpent: SerpentLook
var _boat := Node3D.new()
var _seats: Array[Node3D] = []
var _oars: Array[Node3D] = []
var _surf: AudioStreamPlayer3D
var _state := "gone"  # rise, sway, slam, dive, spit, swell, sink
var _since := 0.0
var _angle := 0.0  # where round the rock it comes out of the water
var _yaw := 0.0  # which way it strikes
var _swells: Array[Dictionary] = []
var _next_move := 0.0
var _waiting := 0.0  # host: before it comes
var _beaten := false  # until you have been away
var _lonely := 0.0
var _splash := 0.0
var _passer: Node3D
var _next_pass := 25.0
var _last := ""


func _ready() -> void:
	place = "sea"
	super()
	_surf = game.sounds.loop_at(self, preload("res://audio/surf.wav"), "Effects", Vector3(0, 0, -112), -2.0, 14.0, 75.0)
	_build_boat()
	_passer = Node3D.new()
	add_child(_passer)
	var hide_ := paint(Color(0.05, 0.09, 0.13))
	for i in 6:
		var hump := part(_passer, ball(12), hide_, Vector3(i * 7.5, 0, 0), Vector3.ZERO, Vector3(8.5 - i * 0.7, 6.5 - 0.8 * i, 3.5 - 0.3 * i))
		part(hump, cone(0.0, 0.16, 0.5, 4), hide_, Vector3(0, 0.6, 0), Vector3(0, 0, -20), Vector3(1.4, 1, 0.3))
	_passer.visible = false
	var life := ShoreLife.new()
	life.game = game
	add_child(life)


func _exit_tree() -> void:
	for p: Player in game.players.values():
		if p.holder in _seats:
			p.holder = null


func _build_boat() -> void:
	add_child(_boat)
	_boat.position = AWAY
	var wood := paint(Color(0.42, 0.26, 0.15))
	var dark := paint(Color(0.24, 0.14, 0.1))
	for m: StandardMaterial3D in [wood, dark]:
		Arena.wear(m)
		m.uv1_world_triplanar = false
	# Her front is at -z
	for i in 9:
		var along := lerpf(-1.9, 1.7, i / 8.0)
		var wide := 0.78 * sqrt(maxf(0.04, 1.0 - pow(absf(along + 0.0) / 2.15, 2.4))) * (1.0 if along > -1.0 else 0.92)
		for side: float in [-1.0, 1.0]:
			part(_boat, box(), wood if i % 2 else dark, Vector3(wide * side * 0.97, 0.36, along), Vector3(0, 0, -16 * side), Vector3(0.07, 0.42, 0.47))
			part(_boat, box(), dark, Vector3(wide * side * 1.06, 0.58, along), Vector3.ZERO, Vector3(0.12, 0.07, 0.47))
			part(_boat, box(), wood, Vector3(wide * side * 0.52, 0.13, along), Vector3(0, 0, 24 * side), Vector3(wide * 0.95, 0.06, 0.46))
	part(_boat, cone(0.05, 0.09, 0.95, 5), dark, Vector3(0, 0.55, -2.05), Vector3(-24, 0, 0))
	part(_boat, ball(7), paint(Color(1.0, 0.7, 0.3), 2.6), Vector3(0, 0.98, -2.25), Vector3.ZERO, Vector3(0.18, 0.24, 0.18))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.35)
	lamp.light_energy = 2.6
	lamp.omni_range = 6.0
	lamp.position = Vector3(0, 1.3, -2.2)
	_boat.add_child(lamp)
	for z: float in [-0.85, 0.2, 1.15]:
		part(_boat, box(), wood, Vector3(0, 0.4, z), Vector3.ZERO, Vector3(1.4, 0.06, 0.32))
	for spot: Vector3 in [Vector3(0, 0.3, 0.2), Vector3(0, 0.3, -0.95), Vector3(0.3, 0.3, 1.2), Vector3(-0.35, 0.3, 1.2)]:
		var seat := Node3D.new()
		seat.position = spot
		_boat.add_child(seat)
		_seats.append(seat)
	for side: float in [-1.0, 1.0]:
		var oar := Node3D.new()
		oar.position = Vector3(0.8 * side, 0.64, 0.0)
		_boat.add_child(oar)
		part(oar, cone(0.03, 0.035, 2.1, 5), wood, Vector3(0.55 * side, 0, 0), Vector3(0, 0, 90))
		part(oar, box(), wood, Vector3(1.65 * side, 0, 0), Vector3.ZERO, Vector3(0.5, 0.03, 0.2))
		_oars.append(oar)


static func berth(at: int) -> Vector3:
	return AWAY if at == 0 else ROCK + _towards_land() * (WIDE + 1.7) + Vector3.DOWN * 1.2


static func _towards_land() -> Vector3:
	return ((LairCliffs.JETTY - ROCK) * Vector3(1, 0, 1)).normalized()


static func on_rock(where: Vector3) -> bool:
	return flat(where, ROCK) < WIDE + 1.0 and where.y > ROCK.y - 0.6 and where.y < 60.0


func there() -> Array:
	return game.players.values().filter(func(p: Player) -> bool: return not p.is_bot and on_rock(p.global_position))


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	var at := me.global_position
	var wet := at.y < ROCK.y - 1.85 and at.z < LairCliffs.STRAND - 6.0 or at.y < ROCK.y - 1.6 and at.z < LairCliffs.STRAND - 12.5  # up to your waist, or worse
	if me.is_local and wet and me.holder == null:
		ask("swim")
	if me.is_local and _blow < 0.0 and me.is_on_floor() and over_hole(me.global_position):
		_blow = 0.0  # do not ask twice
		ask("blow")
	if afloat.going >= 0.0 or flat(me.global_position, _boat.position) > 3.2 or absf(me.global_position.y - _boat.position.y) > 3.0:
		return
	tag.hang(_boat.position + Vector3.UP * 1.9, key)
	if pressed:
		ask("row")


# --- The host ---

func asked(who: int, what: String, _data: Variant) -> void:
	var p: Player = game.players.get(who)
	match what:
		"state":
			tell("boat", afloat, who)
			if up:
				tell("rise", [_angle, health, full], who)
		"row":
			if p and afloat.going < 0.0 and flat(p.global_position, _boat.position) < 4.5:
				var riders := [who]
				for other: Player in game.players.values():
					if not other.is_bot and other.peer_id != who and riders.size() < _seats.size() and flat(other.global_position, _boat.position) < 4.5 and other.holder == null:
						riders.append(other.peer_id)
				tell("boat", {"at": afloat.at, "going": 0.0, "riders": riders})
		"blow":
			if p and flat(p.global_position, LairShore.BLOWHOLE) < 4.0 and Time.get_ticks_msec() > _breath:
				_breath = Time.get_ticks_msec() + 1500
				tell("blow")
		"swim":
			if p and Time.get_ticks_msec() > _swum.get(who, 0):
				wash(p, LairCliffs.STRAND - 5.0)


var _swum := {}  # who -> until when they are being washed ashore


## The sea takes somebody back to the beach. False when they were nowhere near it.
func wash(who: Player, from := ROCK.z + 25.0) -> bool:
	if who.is_bot or who.global_position.z > from:
		return false
	_swum[who.peer_id] = Time.get_ticks_msec() + 1500
	who.health = 100.0
	var ashore := ASHORE
	if who.global_position.z > ROCK.z + 25.0:  # off the beach: not far from where you went in
		for x: float in [-30.5, -13.0, 10.5, 21.0, 30.0]:
			if absf(x - who.global_position.x) < absf(ashore.x - who.global_position.x):
				ashore.x = x
	tell("washed", [who.peer_id, ashore])
	return true


## A spell went from here to there and reaches this far round its end.
func struck(from: Vector3, to: Vector3, reach: float, _by: int, spell: String) -> void:
	if not up or _state in ["rise", "sink", "dive"]:
		return
	var heart := serpent.heart()
	if Geometry3D.get_closest_point_to_segment(heart, from, to).distance_to(heart) > 1.5 + reach:
		return
	var harm: float = Items.shot(spell).get("damage", 12.0) * (2.0 if _state == "slam" and _since > SLAM.wind else 1.0)
	health = maxf(0.0, health - harm)
	tell("hit", health)
	if health <= 0.0:
		_beaten = true
		tell("sunk", there().map(func(p: Player) -> int: return p.peer_id))


func _physics_process(delta: float) -> void:
	_run_swells(delta)
	if not multiplayer.is_server():
		return
	if afloat.going >= TRIP:
		tell("boat", {"at": 1 - int(afloat.at), "going": -1.0, "riders": []})
	var here := there()
	if here.is_empty():
		_lonely += delta
		_waiting = 0.0
		if _lonely > 2.5:
			_beaten = false
			if up:
				tell("sink")
			if afloat.at == 1 and afloat.going < 0.0:
				tell("boat", {"at": 1, "going": 0.0, "riders": []})  # it knows the way back
		return
	_lonely = 0.0
	if not up:
		if not _beaten and _state == "gone":
			_waiting += delta
			if _waiting > 3.5:
				full = HEALTH + EACH_MORE * (here.size() - 1)
				health = full
				_next_move = 3.2
				tell("rise", [randf() * TAU, health, full])
		return
	_next_move -= delta
	if _next_move <= 0.0:
		_strike(here)


func _strike(here: Array) -> void:
	var prey: Player = here.pick_random()
	var angry := health < full * 0.5
	var moves := ["slam", "spit", "swell"]
	moves.erase(_last)
	_last = moves.pick_random()
	match _last:
		"slam":
			var foot := ROCK + _out(_angle) * RIM
			var way := prey.global_position - foot
			var yaw := atan2(-way.x, -way.z)
			var from := foot + way.normalized() * 2.6
			game.climb.marks.lay.rpc(PLACE_ID, "jaw", ROCK.y, [[from.x, from.z, yaw, SLAM.long, SLAM.wide, SLAM.wind]], SLAM.wind, SLAM.damage)
			tell("slam", yaw)
			_next_move = SLAM.wind + SLAM.lies + (0.9 if angry else 1.7)
		"spit":
			var marks := []
			for k in 5 if angry else 3:
				var around := [prey.global_position]
				for n in 3 if angry else 2:
					around.append(ROCK + _out(randf() * TAU) * sqrt(randf()) * (WIDE - 1.0))
				for p: Player in here:
					if p != prey:
						around.append(p.global_position)
				for spot: Vector3 in around:
					marks.append([spot.x + randf_range(-0.8, 0.8) * k, spot.z + randf_range(-0.8, 0.8) * k, 0.0, SPIT.size, 0.0, SPIT.wait + SPIT.between * k])
			game.climb.marks.lay.rpc(PLACE_ID, "boot", ROCK.y, marks, SPIT.wait, SPIT.damage)
			tell("spit", (5 if angry else 3) * SPIT.between + SPIT.wait)
			_next_move = (5 if angry else 3) * SPIT.between + SPIT.wait + (0.7 if angry else 1.4)
		"swell":
			var waits := [SWELL.wind]
			if angry:
				waits.append(SWELL.wind + 1.15)
			tell("swell", [randf() * TAU, waits])
			_next_move = waits.back() + 2.0 * WIDE / SWELL.speed + 0.9


const PLACE_ID := -77  # whose marks they are


static func _out(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))


# --- What everyone sees ---

func happen(what: String, data: Variant) -> void:
	match what:
		"boat":
			_board(data)
		"blow":
			_blow = 0.0
			_blown = false
			game.sounds.play_at("boil", LairShore.BLOWHOLE, 2.0)
		"rise":
			_angle = data[0]
			health = data[1]
			full = data[2]
			up = true
			if serpent == null:
				serpent = SerpentLook.new()
				add_child(serpent)
			serpent.foot = _foot()
			serpent.head_at = _foot() + Vector3.DOWN * 5.0
			_go("rise")
			game.sounds.play_at("leviathan", _foot(), 4.0)
			game.sounds.cross_to("gladiators")
			_spout(_foot(), 3.0)
		"hit":
			health = data
			serpent.pain = 1.0
			game.sounds.play_at("snarl", serpent.heart(), -2.0)
			Effects.burst(game.effects, serpent.heart(), Color(0.4, 1.0, 0.8), 1.2)
		"slam":
			_yaw = data
			_go("slam")
			game.sounds.play_at("moan", _foot(), 2.0)
		"spit":
			_go("spit")
			_spits = data
			game.sounds.play_at("snarl", _foot() + Vector3.UP * 4.0, 2.0)
		"swell":
			_go("dive")
			_spits = data[1].back() + 0.4
			_angle = data[0]
			for wait: float in data[1]:
				_swells.append({"way": -_out(_angle), "along": -WIDE - 5.0 - wait * SWELL.speed, "node": _swell(), "had": {}})
		"sunk":
			up = false
			_go("sink")
			game.climb.marks.clear(PLACE_ID)
			game.sounds.play_at("leviathan", _foot(), 6.0)
			game.sounds.play("win", -4.0)
			game.sounds.cross_to("music")
			var me := multiplayer.get_unique_id()
			if me in data:
				game.did("serpent")
				game.keeper.spill(ROCK + Vector3.UP * 1.2, PRIZE)
		"sink":
			up = false
			_go("sink")
			game.climb.marks.clear(PLACE_ID)
			game.sounds.cross_to("music")
		"washed":
			var p: Player = game.players.get(data[0])
			var ashore: Vector3 = data[1]
			if p:
				_spout(p.global_position, 1.2)
				p.jump_to(ashore + Vector3(randf_range(-1.5, 1.5), 0, 0))
				_spout(ashore + Vector3(0, -0.3, -1.5), 0.8)
				game.sounds.play_at("splash", ashore, 0.0)
				if p.is_local:
					p.rotation.y = 0.0
					p.push(Vector3(0, 3.0, 5.0))


var _spits := 0.0  # how long this takes


func _go(state: String) -> void:
	_state = state
	_since = 0.0


func _foot() -> Vector3:
	return ROCK * Vector3(1, 0, 1) + Vector3.UP * LairCliffs.SEA + _out(_angle) * RIM


func _spout(where: Vector3, size: float) -> void:
	game.sounds.play_at("splash", where, 3.0)
	Effects.shockwave(game.effects, Vector3(where.x, maxf(where.y, LairCliffs.SEA + 0.1), where.z), Color(0.6, 0.85, 0.95), 1.6 * size)
	var foam := paint(Color(0.75, 0.87, 0.92), 0.25)
	for i in 14:
		var drop := part(game.effects, ball(6), foam, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * randf_range(0.15, 0.4) * size)
		drop.global_position = where
		var out := _out(randf() * TAU) * randf_range(0.6, 2.2) * size
		var tween := drop.create_tween()
		tween.tween_property(drop, "global_position", where + out * 0.5 + Vector3.UP * randf_range(1.2, 2.6) * size, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(drop, "global_position", where + out + Vector3.DOWN * 0.6, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(drop.queue_free)


func _board(data: Dictionary) -> void:
	var was := afloat
	afloat = data.duplicate()
	if data.going >= 0.0:
		for i in (data.riders as Array).size():
			var p: Player = game.players.get(data.riders[i])
			if p:
				p.holder = _seats[i]
				if p.is_local:
					var way := berth(1 - int(data.at)) - berth(data.at)
					p.rotation.y = atan2(-way.x, -way.z)
		if not (data.riders as Array).is_empty():
			game.sounds.play_at("plop", _boat.position)
	else:
		var i := 0
		for who: int in was.riders:
			var p: Player = game.players.get(who)
			if p and p.holder in _seats:
				p.holder = null
				if p.is_local:
					var side := (i - 1.5) * 0.7
					p.jump_to(Vector3(15.6, 0.75, -120.5 + side) if data.at == 0 else ROCK + _towards_land() * (WIDE - 1.6) + _towards_land().cross(Vector3.UP) * side + Vector3.UP * 0.3)
			i += 1


# --- The hole that breathes ---

const GURGLE := 0.75  # before it blows
const LIFT := 24.5  # straight up, with time to steer onto the cliff
var _breath := 0  # host: when it may blow again
var _blow := -1.0  # how long ago it was woken
var _blown := false
var _sigh := 3.0


static func over_hole(where: Vector3) -> bool:
	return flat(where, LairShore.BLOWHOLE) < 1.15 and where.y < 1.2


## Stand on it, and it throws you higher than the cliff. Where you come down is up to you.
func _breathe_out(delta: float) -> void:
	var me := game.local_player()
	if _blow < 0.0:
		_sigh -= delta
		if _sigh < 0.0:  # so you wonder what it does
			_sigh = randf_range(3.5, 6.0)
			_jet(1.7, 7)
		return
	_blow += delta
	if _blow > GURGLE and not _blown:
		_blown = true
		_jet(LairCliffs.TOP + 1.5, 26)
		game.sounds.play_at("splash", LairShore.BLOWHOLE, 6.0)
		game.sounds.play_at("boom", LairShore.BLOWHOLE, -6.0)
		if me and me.holder == null and over_hole(me.global_position):
			me.push(Vector3(0, LIFT, 0))
	if _blow > 2.2:
		_blow = -1.0


func _jet(high: float, drops: int) -> void:
	var foam := paint(Color(0.72, 0.88, 0.92), 0.35)
	var from := LairShore.BLOWHOLE
	var time := 0.22 + high * 0.03
	for i in 2:  # the water itself, thinner as it goes up
		var tall := high * (1.0 if i == 0 else 0.6)
		var water := ShaderMaterial.new()
		water.shader = preload("res://shaders/jet.gdshader")
		var pillar := part(game.effects, cone(0.2 + 0.2 * i, 0.3 + 0.2 * i, 1.0, 9), water, Vector3.ZERO, Vector3(0, i * 25, 0), Vector3(1, 0.05, 1))
		(pillar.mesh as CylinderMesh).cap_top = false
		pillar.global_position = from
		var tween := pillar.create_tween()
		tween.tween_method(func(t: float) -> void:
			pillar.scale.y = maxf(0.02, tall * (1.0 - (t - 1.0) * (t - 1.0)))
			pillar.global_position.y = from.y + pillar.scale.y / 2.0
			water.set_shader_parameter("fade", 0.35 * maxf(0.0, t - 1.0)), 0.0, 2.0, time * 2.2)
		tween.tween_callback(pillar.queue_free)
	for i in drops:
		var drop := part(game.effects, ball(6), foam, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * randf_range(0.08, 0.26))
		drop.global_position = from
		var out := _out(randf() * TAU) * randf_range(0.3, 1.8)
		var top := high * randf_range(0.5, 1.05)
		var tween := drop.create_tween()
		tween.tween_property(drop, "global_position", from + out * 0.5 + Vector3.UP * top, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(drop, "global_position", from + out, time * 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(drop.queue_free)


func _process(delta: float) -> void:
	_breathe_out(delta)
	_move_boat(delta)
	_pass_by(delta)
	var eye := get_viewport().get_camera_3d()
	if eye:
		var at := eye.global_position
		_surf.global_position = Vector3(at.x, 0.0, minf(at.z, -110.0))
	if serpent:
		_since += delta
		_move_serpent(delta)


func _move_boat(delta: float) -> void:
	var from := berth(afloat.at)
	var to := berth(1 - int(afloat.at))
	var time := Time.get_ticks_msec() / 1000.0
	var part_ := 0.0
	if afloat.going >= 0.0:
		afloat.going += delta
		part_ = clampf(afloat.going / TRIP, 0.0, 1.0)
		part_ = part_ * part_ * (3.0 - 2.0 * part_)
		_splash -= delta
		if _splash < 0.0:
			_splash = 1.15
			game.sounds.play_at("pluck", _boat.position, -9.0)
	var here := from.lerp(to, part_)
	here.x += sin(part_ * PI) * 5.0
	here.y = -0.28 + 0.08 * sin(time * 1.3) + 0.12 * sin(part_ * PI) * sin(time * 1.9)
	var way := to - from if int(afloat.at) == 0 else from - to
	var yaw := atan2(-way.x, -way.z)
	if afloat.going >= 0.0 and int(afloat.at) == 1:
		yaw += PI * smoothstep(0.0, 0.14, part_)
	_boat.position = here
	_boat.rotation = Vector3(0.03 * sin(time * 1.6), lerp_angle(_boat.rotation.y, yaw, minf(1.0, delta * 2.5)), 0.05 * sin(time * 1.1))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var stroke := time * 5.4 if afloat.going >= 0.0 else 0.0
		_oars[i].rotation = Vector3(0, side * 0.5 * sin(stroke), side * (-0.32 + 0.2 * cos(stroke)))


func _move_serpent(delta: float) -> void:
	var foot := _foot()
	var inward := -_out(_angle)
	var prey := ROCK + Vector3.UP
	var least := INF
	for p: Player in there():
		if p.global_position.distance_to(foot) < least:
			least = p.global_position.distance_to(foot)
			prey = p.chest_position()
	var sway := Vector3(sin(_since * 0.9), 0.35 * sin(_since * 1.7), cos(_since * 0.7)) * 0.9
	var goal := foot + inward * 1.8 + Vector3.UP * 6.6 + sway
	var pace := 2.6
	serpent.lies = false
	serpent.bite = 0.15 + 0.15 * sin(_since * 2.0)
	serpent.watches = prey
	var way := Vector3(-sin(_yaw), 0, -cos(_yaw))
	match _state:
		"rise":
			if _since > 1.6:
				_go("sway")
		"slam":
			serpent.watches = foot + way * 30.0 + Vector3.UP * 1.5
			if _since < SLAM.wind - 0.22:
				goal = foot - way * 1.5 + Vector3.UP * (9.5 + _since)
				serpent.bite = 1.0
				pace = 4.0
			elif _since < SLAM.wind + SLAM.lies:
				goal = foot + way * 10.5
				goal.y = ROCK.y + 0.75
				pace = 17.0
				serpent.lies = _since > SLAM.wind - 0.05
				if _since >= SLAM.wind and _since - delta < SLAM.wind:
					game.sounds.play_at("boom", goal, -2.0)
					Effects.shockwave(game.effects, goal, Color(0.4, 0.95, 0.8), 3.2)
					Effects.dust(game.effects, goal, Vector3.UP)
			else:
				_go("sway")
		"spit":
			serpent.bite = 0.5 + 0.5 * absf(sin(_since * 4.2))
			goal += Vector3.UP * 1.6
			serpent.watches = ROCK + Vector3.UP * 14.0
			if _since > _spits:
				_go("sway")
		"dive":
			goal = serpent.foot + Vector3.DOWN * 6.0
			pace = 3.5
			if serpent.head_at.y > LairCliffs.SEA and serpent.head_at.y < LairCliffs.SEA + 1.6 and _splash_at(delta):
				_spout(serpent.head_at, 2.0)
			if _since > 1.0 and _since - delta <= 1.0:
				serpent.foot = foot
				serpent.head_at = foot + Vector3.DOWN * 6.0
			if _since > _spits:
				_go("sway")
				_spout(foot, 2.4)
		"sink":
			goal = serpent.foot + Vector3.DOWN * 7.0
			serpent.bite = 1.0
			pace = 1.5
			if _since > 0.9 and _since - delta <= 0.9:
				_spout(serpent.foot, 3.0)
			if _since > 3.5:
				serpent.queue_free()
				serpent = null
				_state = "gone"
				return
	if _state != "dive" and _state != "sink":
		serpent.foot = foot
	serpent.head_at = serpent.head_at.lerp(goal, minf(1.0, delta * pace))


var _splashed := 0.0


func _splash_at(delta: float) -> bool:
	_splashed -= delta
	if _splashed > 0.0:
		return false
	_splashed = 1.0
	return true


## A wave right across the rock. Jump it.
func _swell() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var water := paint(Color(0.12, 0.42, 0.5), 0.3)
	var foam := paint(Color(0.78, 0.9, 0.94), 0.4)
	for i in 15:
		var x := (i - 7) * 1.35
		part(node, ball(8), water, Vector3(x, 0.12, 0.3), Vector3.ZERO, Vector3(1.9, 1.15, 1.9))
		part(node, ball(7), foam, Vector3(x + 0.3, 0.55, -0.2), Vector3.ZERO, Vector3(1.0, 0.42 + 0.16 * (i % 3), 0.7))
	node.visible = false
	return node


func _run_swells(delta: float) -> void:
	for swell: Dictionary in _swells.duplicate():
		swell.along += SWELL.speed * delta
		var node: Node3D = swell.node
		var here: float = swell.along
		if here > WIDE + 5.0:
			node.queue_free()
			_swells.erase(swell)
			continue
		var way: Vector3 = swell.way
		node.visible = here > -WIDE - 6.0
		node.position = ROCK + way * here
		node.rotation.y = atan2(-way.x, -way.z)
		var over := clampf((WIDE + 2.0 - absf(here)) / 2.0, 0.0, 1.0)
		node.scale = Vector3(1, 1, 1)
		node.position.y = ROCK.y - 1.4 + 1.4 * over
		if here > -WIDE - 1.0 and here - SWELL.speed * delta <= -WIDE - 1.0:
			game.sounds.play_at("splash", node.position, 4.0)
		if not multiplayer.is_server():
			continue
		for p: Player in there():
			if swell.had.has(p.peer_id) or absf((p.global_position - ROCK).dot(way) - here) > 0.65 or p.global_position.y > ROCK.y + SWELL.high:
				continue
			swell.had[p.peer_id] = true
			if p.armor_time <= 0.0:
				game._push.rpc(p.peer_id, way * SWELL.knock + Vector3.UP * 4.0)
			game._server_damage(p, SWELL.damage)


## Now and then something goes by, a long way out, whether you see it or not.
func _pass_by(delta: float) -> void:
	_next_pass -= delta
	if _next_pass < 0.0:
		_next_pass = randf_range(50.0, 100.0)
		if up:
			return
		_passing = 0.0
		_passer.visible = true
		var eye := get_viewport().get_camera_3d()
		if eye and eye.global_position.z < -85.0:
			game.sounds.play_at("leviathan", Vector3(-20, 0, -165), 0.0)
	if not _passer.visible:
		return
	_passing += delta
	_passer.position = Vector3(-75.0 + _passing * 5.0, -5.0, -212.0)
	for i in _passer.get_child_count():
		var hump: Node3D = _passer.get_child(i)
		hump.position.y = 3.6 * sin(_passing * 0.9 + i * 0.9) + 2.4 * minf(1.0, minf(_passing / 4.0, (26.0 - _passing) / 4.0)) - 0.5
	if _passing > 26.0:
		_passer.visible = false


var _passing := 0.0
