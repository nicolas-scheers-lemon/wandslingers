class_name Garden
extends Node3D
## What lives in the witch garden: plants to pick, a mandrake to catch, a wishing well and a cat.
## With friends over, the host decides (see _ask_garden in main.gd) and everyone sees the same.

const GROWING := 150.0  # seconds before a picked plant is ripe again
const MANDRAKE_GROWING := 240.0
const PLANT_COINS := 2
const MANDRAKE_COINS := 8
const RUN_SPEED := 5.2
const CATCH := 1.15
const COLORS: Array[Color] = [Color(0.6, 0.75, 1.0), Color(1.0, 0.35, 0.45), Color(0.95, 0.9, 0.75), Color(1.0, 0.65, 0.25)]
## Round the garden and back; see the scenery in lair_grounds.gd.
const TRACK: Array[Vector3] = [Vector3(-11.2, 0, -10.8), Vector3(-15.5, 0, -10.6), Vector3(-19.7, 0, -11.6), Vector3(-19.7, 0, -17.6), Vector3(-15.0, 0, -18.9),
	Vector3(-13.4, 0, -22.0), Vector3(-13.0, 0, -25.6), Vector3(-7.0, 0, -25.8), Vector3(-5.9, 0, -20.2), Vector3(-7.0, 0, -14.4)]

static var ripe_at: Array[int] = []  # when each plant is ripe, in the game's own milliseconds; kept while you duel
static var mandrake_at := 0

var game: Game

var woodland := Woodland.new()  # the forest behind it
var frog := Frog.new()
var bell := NightBell.new()

var _plants: Array[Node3D] = []
var _tops: Array[Node3D] = []  # what sways, and disappears when picked
var _tuft := Node3D.new()
var _runner := Node3D.new()
var _legs: Array[Node3D] = []
var _path := PackedVector3Array()
var _run := -1.0  # metres run so far, or -1 when it is in the ground
var _asked := 0  # when you last asked the host for something
var _cat := Node3D.new()
var _cat_head := Node3D.new()
var _cat_tail := Node3D.new()
var _cat_lids: Array[Node3D] = []
var _purring := 0.0
var _pupils: Array[Node3D] = []


func _ready() -> void:
	if ripe_at.is_empty():
		for i in LairGrounds.BEDS.size() * 2:
			ripe_at.append(0 if i % 3 == 0 else Time.get_ticks_msec() + int(GROWING * 1000.0 * i / 9.0))
	for i in ripe_at.size():
		_grow_plant(i)
	_make_mandrake()
	_make_cat()
	woodland.game = game
	add_child(woodland)
	frog.game = game
	add_child(frog)
	bell.position = LairGrounds.BELL
	bell.rotation_degrees.y = 200.0
	add_child(bell)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var me := game.local_player()
	for i in _plants.size():
		var grown := grown(i)
		_tops[i].scale = Vector3.ONE * (0.18 + 0.82 * grown * grown)
		_tops[i].rotation = Vector3(sin(now / 700.0 + i * 1.9) * 0.07, 0, cos(now / 850.0 + i) * 0.07) * (2.0 if grown >= 1.0 else 1.0)
		(_plants[i].get_node("Glow") as Node3D).visible = grown >= 1.0
	if me:
		for eye in _pupils:  # the eye plants stare at you
			var to: Vector3 = eye.global_position.direction_to(me.chest_position())
			eye.get_child(0).global_position = eye.global_position + to * 0.17 * eye.global_basis.get_scale().x
	_tuft.visible = _run < 0.0 and now > mandrake_at
	_tuft.rotation.z = sin(now / 90.0) * 0.12 * maxf(0.0, sin(now / 900.0))
	_chase(delta, me)
	_be_a_cat(delta, me)


func grown(i: int) -> float:
	return clampf(1.0 - (ripe_at[i] - Time.get_ticks_msec()) / (GROWING * 1000.0), 0.0, 1.0)


func spot(i: int) -> Vector3:
	return LairGrounds.BEDS[i / 2] + Vector3(-0.7 if i % 2 == 0 else 0.7, 0.36, 0)


# --- What you can do ---

## Whatever is closest shows its tag; E uses it.
func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	var at := me.global_position
	if at.z > LairGrounds.YARD.end.y + 1.0 or at.x > LairGrounds.YARD.end.x or absf(at.y) > 3.0:
		return
	var best := 1.9
	var what := ""
	var which := 0
	var over := Vector3.ZERO
	for i in _plants.size():
		var away := _flat(at, spot(i))
		if away < best and grown(i) >= 1.0:
			best = away
			what = "pick"
			which = i
			over = spot(i) + Vector3.UP * 1.75
	if _tuft.visible and _flat(at, LairGrounds.PATCH) < best:
		best = _flat(at, LairGrounds.PATCH)
		what = "pull"
		over = LairGrounds.PATCH + Vector3.UP * 1.5
	if _flat(at, LairGrounds.WELL) < best:
		best = _flat(at, LairGrounds.WELL)
		what = "wish"
		over = LairGrounds.WELL + Vector3(0, 2.0, 0)
	if _flat(at, LairGrounds.BELL) < minf(best, 1.6):
		best = _flat(at, LairGrounds.BELL)
		what = "ring"
		over = LairGrounds.BELL + Vector3.UP * 3.0
	if _flat(at, LairGrounds.TORII) < minf(best, 1.8):
		best = _flat(at, LairGrounds.TORII)
		what = "climb"
		over = LairGrounds.TORII + Vector3(-0.4, 2.2, 0)
	if _flat(at, _cat.global_position) < minf(best, 1.7):
		what = "pet"
		over = _cat.global_position + Vector3.UP * 1.3
	if what == "":
		return
	if what == "wish":
		tag.hang(over, key if game.profile.coins > 0 else "", 1)
		if pressed and not game.profile.spend(1):
			game.sounds.play("fizzle", -4.0)
			return
	else:
		tag.hang(over, key)
	if pressed:
		if what == "wish":
			game.keeper._restock()  # the slates in the shops show your coins
		_ask(what, which)


func _ask(what: String, which: int) -> void:
	_asked = Time.get_ticks_msec()
	game.ask_garden(what, which)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## On the host: whether this can happen now.
func allows(what: String, which: int) -> bool:
	match what:
		"pick": return which >= 0 and which < ripe_at.size() and grown(which) >= 1.0
		"pull": return _run < 0.0 and Time.get_ticks_msec() > mandrake_at
		"catch": return _run >= 0.0
		"lead": return woodland.allows(which)
	return what in ["wish", "pet", "ring", "climb"]


## Something happened, here or at the friend's end. The seed makes it the same everywhere.
func happen(what: String, which: int, mine: bool, seed_: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_
	var now := Time.get_ticks_msec()
	match what:
		"pick":
			ripe_at[which] = now + int(GROWING * 1000.0 * luck.randf_range(0.85, 1.25))
			game.sounds.play_at("pluck", spot(which))
			Effects.burst(game.effects, spot(which) + Vector3.UP * 0.6, COLORS[which % COLORS.size()], 0.8)
			game.keeper.spill(spot(which) + Vector3.UP * 0.7, PLANT_COINS)
		"pull":
			_start_run(luck)
		"catch":
			var where := _runner.global_position
			_bury()
			game.sounds.play_at("pluck", where)
			Effects.burst(game.effects, where + Vector3.UP * 0.5, Color(0.8, 0.6, 0.35), 1.2)
			game.keeper.spill(where + Vector3.UP * 0.8, MANDRAKE_COINS)
		"lead":
			woodland.lead(luck)
		"wish":
			_wish(luck.randf(), mine)
		"ring":  # friends who are elsewhere hear it too
			bell.ring()
			game.sounds.play_at("toll", bell.global_position + Vector3.UP * 2.0, 6.0)
		"climb":
			Effects.shockwave(game.effects, LairGrounds.TORII + Vector3.UP * 0.1, Color(1.0, 0.45, 0.25), 3.0)
			game.sounds.play_at("coo", LairGrounds.TORII + Vector3.UP, 4.0)
			game.sounds.play_at("gong", LairGrounds.TORII + Vector3.UP * 2.0, 2.0)
		"pet":
			_purring = 3.0
			game.sounds.play_at("purr", _cat.global_position)
			_hearts()


func _wish(luck: float, mine: bool) -> void:
	var water := LairGrounds.WELL + Vector3.UP * 0.6
	game.sounds.play_at("splash", water)
	Effects.burst(game.effects, water, Color(0.4, 0.7, 1.0), 0.7)
	if luck < 0.16:  # the well throws it back, with friends
		game.sounds.play_at("potion", water)
		if mine:
			game.keeper.spill(water + Vector3.UP * 0.8, 6 if luck < 0.04 else 3)
	elif luck < 0.28:  # something in the garden is suddenly ripe
		var slowest := 0
		for i in ripe_at.size():
			if ripe_at[i] > ripe_at[slowest]:
				slowest = i
		ripe_at[slowest] = Time.get_ticks_msec()
		game.sounds.play_at("heal", spot(slowest))
		Effects.shockwave(game.effects, spot(slowest), COLORS[slowest % COLORS.size()], 1.4)


## How far along everything is, for a friend who arrives: milliseconds to go, as clocks differ.
static func state() -> Dictionary:
	var now := Time.get_ticks_msec()
	return {"plants": ripe_at.map(func(at: int) -> int: return maxi(0, at - now)), "mandrake": maxi(0, mandrake_at - now),
		"wisp": maxi(0, Woodland.back_at - now), "spot": Woodland.spot, "hops": Woodland.hops, "swing": LairGrounds.swing_beat()}


static func adopt(state_: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	ripe_at.clear()
	for left: int in state_.plants:
		ripe_at.append(now + left)
	mandrake_at = now + int(state_.mandrake)
	Woodland.back_at = now + int(state_.wisp)
	Woodland.spot = clampi(state_.spot, 0, Woodland.HIDEOUTS.size() - 1)
	Woodland.hops = state_.hops
	LairGrounds.swing_start = now - int(state_.swing)


# --- The mandrake ---

func _start_run(luck: RandomNumberGenerator) -> void:
	var lap := TRACK.duplicate()
	if luck.randf() < 0.5:
		lap.reverse()
	_path = PackedVector3Array([LairGrounds.PATCH])
	for corner: Vector3 in lap:
		_path.append(corner + Vector3(luck.randf_range(-0.5, 0.5), 0, luck.randf_range(-0.4, 0.4)))
	_path.append(LairGrounds.PATCH)
	_run = 0.0
	_runner.position = LairGrounds.PATCH
	_runner.show()
	game.sounds.play_at("shriek", LairGrounds.PATCH, 2.0)
	Effects.dust(game.effects, LairGrounds.PATCH, Vector3.UP)
	Effects.burst(game.effects, LairGrounds.PATCH + Vector3.UP * 0.3, Color(0.5, 0.35, 0.22), 1.3)


func _chase(delta: float, me: Player) -> void:
	if _run < 0.0:
		return
	var before := _run
	_run += RUN_SPEED * delta
	var left := _run
	for i in _path.size() - 1:
		var step := _path[i].distance_to(_path[i + 1])
		if left <= step:
			var way := _path[i].direction_to(_path[i + 1])
			var side := way.cross(Vector3.UP) * sin(_run * 1.1) * 0.35
			_runner.position = _path[i] + way * left + side + Vector3.UP * absf(sin(_run * 3.0)) * 0.16
			_runner.rotation.y = lerp_angle(_runner.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 9.0))
			break
		left -= step
		if i == _path.size() - 2:  # home safe
			_bury()
			mandrake_at = Time.get_ticks_msec() + 20000
			return
	_runner.rotation.z = sin(_run * 6.0) * 0.16
	for i in 2:
		_legs[i].rotation.x = sin(_run * 6.0 + PI * i) * 0.9
	if int(before / 14.0) != int(_run / 14.0):
		game.sounds.play_at("shriek", _runner.global_position, -5.0)
	if me and _run > 2.5 and Time.get_ticks_msec() - _asked > 400 and _flat(me.global_position, _runner.global_position) < CATCH and absf(me.global_position.y) < 1.6:
		_ask("catch", 0)


func _bury() -> void:
	_run = -1.0
	_runner.hide()
	mandrake_at = Time.get_ticks_msec() + int(MANDRAKE_GROWING * 1000.0)


func _make_mandrake() -> void:
	var skin := _paint(Color(0.62, 0.44, 0.27))
	var leaf := _paint(Color(0.25, 0.6, 0.25))
	for holder: Node3D in [_tuft, _runner]:
		add_child(holder)
		var crown := 0.05 if holder == _tuft else 0.78
		for i in 6:
			var angle := TAU * i / 6.0
			_part(holder, _spike(0.0, 0.09, 0.55), leaf, Vector3(sin(angle) * 0.13, crown + 0.22, cos(angle) * 0.13), Vector3(cos(angle) * 28, 0, -sin(angle) * 28))
	_tuft.position = LairGrounds.PATCH + Vector3.UP * 0.12
	_part(_tuft, _round(), skin, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(0.4, 0.22, 0.4))
	_part(_runner, _round(), skin, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(0.52, 0.6, 0.48))
	_part(_runner, _spike(0.2, 0.05, 0.3), skin, Vector3(0, 0.27, 0))
	for side: float in [-1.0, 1.0]:
		_part(_runner, _round(), _paint(Color(0.97, 0.95, 0.88), 0.25), Vector3(0.11 * side, 0.66, 0.2), Vector3.ZERO, Vector3.ONE * 0.2)
		_part(_runner, _round(), _paint(Color(0.03, 0.02, 0.03)), Vector3(0.11 * side, 0.66, 0.29), Vector3.ZERO, Vector3.ONE * 0.08)
		_part(_runner, _spike(0.02, 0.06, 0.42), skin, Vector3(0.33 * side, 0.72, 0), Vector3(0, 0, -38 * side))
		var hip := Node3D.new()
		hip.position = Vector3(0.12 * side, 0.3, 0)
		_runner.add_child(hip)
		_part(hip, _spike(0.07, 0.04, 0.32), skin, Vector3(0, -0.14, 0))
		_legs.append(hip)
	_part(_runner, _round(), _paint(Color(0.2, 0.05, 0.06)), Vector3(0, 0.47, 0.21), Vector3.ZERO, Vector3(0.17, 0.2, 0.1))
	_runner.hide()


# --- The cat ---

func _make_cat() -> void:
	var fur := _paint(Color(0.055, 0.05, 0.08))
	_cat.position = LairGrounds.BENCH + Vector3(-0.02, 0.56, 0.35)
	_cat.rotation_degrees.y = -90.0
	add_child(_cat)
	_part(_cat, _round(), fur, Vector3(0, 0.22, -0.06), Vector3(-20, 0, 0), Vector3(0.4, 0.5, 0.5))
	for side: float in [-1.0, 1.0]:
		_part(_cat, _spike(0.05, 0.06, 0.32), fur, Vector3(0.1 * side, 0.15, 0.17))
	_cat_head.position = Vector3(0, 0.53, 0.12)
	_cat.add_child(_cat_head)
	_part(_cat_head, _round(), fur, Vector3.ZERO, Vector3.ZERO, Vector3(0.4, 0.34, 0.34))
	for side: float in [-1.0, 1.0]:
		_part(_cat_head, _spike(0.0, 0.08, 0.18), fur, Vector3(0.12 * side, 0.19, 0), Vector3(0, 0, -12 * side))
		_part(_cat_head, _round(), _paint(Color(0.95, 0.85, 0.2), 1.3), Vector3(0.09 * side, 0.03, 0.13), Vector3.ZERO, Vector3(0.14, 0.15, 0.1))
		_part(_cat_head, _round(), _paint(Color(0.02, 0.02, 0.02)), Vector3(0.09 * side, 0.03, 0.175), Vector3.ZERO, Vector3(0.035, 0.11, 0.03))
		_cat_lids.append(_part(_cat_head, _round(), fur, Vector3(0.09 * side, 0.035, 0.135), Vector3.ZERO, Vector3(0.16, 0.17, 0.12)))
	_part(_cat_head, _round(), _paint(Color(0.9, 0.5, 0.55)), Vector3(0, -0.04, 0.17), Vector3.ZERO, Vector3.ONE * 0.045)
	_cat_tail.position = Vector3(0.2, 0.08, -0.02)
	_cat.add_child(_cat_tail)
	var from := Vector3.ZERO
	for i in 4:
		_part(_cat_tail, _round(), fur, from + Vector3(0.07, -0.02 + 0.03 * i * i, 0), Vector3.ZERO, Vector3(0.2, 0.1, 0.1))
		from += Vector3(0.11, 0.025 * i, 0)


func _be_a_cat(delta: float, me: Player) -> void:
	_purring = maxf(0.0, _purring - delta)
	var time := Time.get_ticks_msec() / 1000.0
	var close := me != null and _flat(me.global_position, _cat.global_position) < 6.0 and absf(me.global_position.y) < 3.0
	var shut := _purring > 0.0 or not close or fmod(time, 4.3) < 0.12  # it naps until you come near
	for lid in _cat_lids:
		lid.visible = shut
	var want := Vector2.ZERO
	if close:
		var to := _cat_head.global_position.direction_to(me.global_position + Vector3.UP * 1.6) * _cat.global_basis
		want = Vector2(clampf(atan2(to.x, to.z), -1.2, 1.2), clampf(-asin(to.y), -0.6, 0.4))
	_cat_head.rotation.y = lerp_angle(_cat_head.rotation.y, want.x, minf(1.0, delta * 5.0))
	_cat_head.rotation.x = lerp_angle(_cat_head.rotation.x, want.y + (0.25 if not close else 0.0), minf(1.0, delta * 5.0))
	_cat_head.rotation.z = sin(time * 3.0) * 0.14 * minf(1.0, _purring)
	_cat_tail.rotation.y = sin(time * (4.0 if _purring > 0.0 else 1.3)) * 0.5


func _hearts() -> void:
	var red := Effects.glow(Color(1.0, 0.35, 0.5))
	for i in 3:
		var heart := Node3D.new()
		game.effects.add_child(heart)
		heart.global_position = _cat.global_position + Vector3(-0.1, 0.85, 0.22 * (i - 1))
		heart.rotation.y = -PI / 2.0
		_part(heart, BoxMesh.new(), red, Vector3.ZERO, Vector3(0, 0, 45), Vector3(0.11, 0.11, 0.04))
		for side: float in [-1.0, 1.0]:
			_part(heart, _round(), red, Vector3(0.04 * side, 0.045, 0), Vector3.ZERO, Vector3(0.115, 0.115, 0.045))
		heart.scale = Vector3.ONE * 0.01
		var tween := heart.create_tween()
		tween.tween_interval(i * 0.25)
		tween.tween_property(heart, "scale", Vector3.ONE * 1.4, 0.25)
		tween.parallel().tween_property(heart, "position:y", heart.position.y + 0.9, 1.4)
		tween.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.2)
		tween.tween_callback(heart.queue_free)


# --- Plants ---

## Four kinds: moonflower, snapper, eye stalk and fire lily.
func _grow_plant(i: int) -> void:
	var plant := Node3D.new()
	plant.position = spot(i)
	add_child(plant)
	_plants.append(plant)
	var top := Node3D.new()
	plant.add_child(top)
	_tops.append(top)
	var stem := _paint(Color(0.2, 0.42, 0.22))
	var color: Color = COLORS[i % 4]
	for k in 4:
		var angle := TAU * k / 4.0 + i
		_part(top, _spike(0.0, 0.1, 0.5), stem, Vector3(sin(angle) * 0.2, 0.13, cos(angle) * 0.2), Vector3(cos(angle) * 58, 0, -sin(angle) * 58))
	match i % 4:
		0:  # moonflowers open to the sky
			for k in 3:
				var foot := Vector3(-0.22 + 0.22 * k, 0, 0.14 * (k % 2))
				var tall := 0.7 + 0.22 * (k % 2)
				_part(top, _spike(0.02, 0.03, tall), stem, foot + Vector3.UP * tall / 2.0)
				_part(top, _spike(0.24, 0.03, 0.2, 6), _paint(color, 1.3), foot + Vector3.UP * (tall + 0.06))
				_part(top, _round(), _paint(Color(1.0, 0.95, 0.6), 1.6), foot + Vector3.UP * (tall + 0.13), Vector3.ZERO, Vector3.ONE * 0.12)
		1:  # snapper: a mouth on a stalk
			_part(top, _spike(0.05, 0.08, 0.8), stem, Vector3(0, 0.4, 0), Vector3(-8, 0, 0))
			for jaw: float in [1.0, -1.0]:
				_part(top, _round(), _paint(color, 0.35), Vector3(0, 0.95 + 0.1 * jaw, 0.08), Vector3(-22 * jaw, 0, 0), Vector3(0.52, 0.22, 0.6))
				for k in 5:
					_part(top, _spike(0.0, 0.035, 0.13, 4), _paint(Color(0.95, 0.93, 0.8)), Vector3(-0.18 + 0.09 * k, 0.95 + 0.045 * jaw, 0.34 - 0.03 * absf(k - 2.0)), Vector3(180 if jaw > 0.0 else 0, 0, 0))
		2:  # eye stalks
			for k in 3:
				var foot := Vector3(-0.25 + 0.25 * k, 0, -0.1 + 0.16 * (k % 2))
				var tall := 0.6 + 0.3 * (k % 2)
				_part(top, _spike(0.03, 0.05, tall), stem, foot + Vector3.UP * tall / 2.0)
				_part(top, _round(), _paint(color, 0.3), foot + Vector3.UP * (tall + 0.12), Vector3.ZERO, Vector3.ONE * 0.36)
				var eye := Node3D.new()
				eye.position = foot + Vector3.UP * (tall + 0.12)
				top.add_child(eye)
				_part(eye, _round(), _paint(Color(0.03, 0.02, 0.05)), Vector3(0, 0, 0.17), Vector3.ZERO, Vector3.ONE * 0.14)
				_pupils.append(eye)
		3:  # fire lily
			_part(top, _spike(0.03, 0.05, 0.75), stem, Vector3(0, 0.37, 0))
			for k in 6:
				var angle := TAU * k / 6.0
				_part(top, _spike(0.0, 0.11, 0.5, 5), _paint(color, 1.5), Vector3(sin(angle) * 0.17, 0.92, cos(angle) * 0.17), Vector3(cos(angle) * 38, 0, -sin(angle) * 38))
			_part(top, _round(), _paint(Color(1.0, 0.9, 0.4), 2.4), Vector3(0, 0.86, 0), Vector3.ZERO, Vector3.ONE * 0.2)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = color
	glow.light_energy = 1.1
	glow.omni_range = 2.6
	glow.position = Vector3(0, 1.1, 0.3)
	plant.add_child(glow)


func _paint(color: Color, shine := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if shine > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = shine
	return m


func _spike(top: float, bottom: float, height: float, sides := 6) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


func _round() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 10
	m.rings = 5
	return m


func _part(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m
