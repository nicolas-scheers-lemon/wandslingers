class_name ItemRules
extends Node3D
## Puts items out in the arena, hands them to mages and makes them work. The server decides; the
## functions at the bottom run on every machine. What there is to find is in items.gd.

const COMES_BACK := 45.0  # seconds until new items appear, once the last ones are taken
const PAGES := 4  # runes to draw before a tome gives up its spell
const SMALL := 0.45  # how big the mushroom leaves you

var game: Game
var spots: Array[ItemSpot] = []
var trying: Array[String] = []  # from --try-items: only these, right in front of you, and back in no time
var _pair_due := 0.0  # when the next two twins appear
var _next_use := {}  # who -> when they may use an item again
var _round := 0  # so a moon called down in one round does not land in the next


## Every machine makes the same spots when it builds the arena.
func lay_out(arena: Arena) -> void:
	clear()
	if not trying.is_empty():
		for i in trying.size():
			_add_spot(arena.spawns[0] + Vector3((i - (trying.size() - 1) / 2.0) * 3.0, 0, -signf(arena.spawns[0].z) * 3.0))
		return
	for where in arena.item_pairs:
		for side: float in [1.0, -1.0]:
			_add_spot(where * Vector3(1, 1, side))
	if arena.prize != "":
		_add_spot(arena.prize_spot)
		spots[-1].prize = true


func clear() -> void:
	_round += 1
	for spot in spots:
		spot.queue_free()
	spots.clear()


func _add_spot(where: Vector3) -> void:
	var spot := ItemSpot.new()
	spot.position = where
	add_child(spot)
	spots.append(spot)


func nearest(where: Vector3, reach: float) -> int:
	var best := -1
	for i in spots.size():
		var away := spots[i].global_position.distance_to(where)
		if spots[i].item != "" and away < reach:
			best = i
			reach = away
	return best


# --- Server only ---

## A round starts with the prize and one pair of twins.
func server_stock() -> void:
	_next_use.clear()
	_pair_due = INF
	for i in spots.size():
		_put_out.rpc(i, "", 0)
	if not trying.is_empty():
		for i in trying.size():
			_put_out.rpc(i, trying[i], Items.uses(trying[i]))
		return
	var pairs: Array = range(game.arena.item_pairs.size())
	if game._fighters().size() <= 2 and pairs.size() > 1:
		pairs = [pairs.pick_random()]
	for pair: int in pairs:  # more mages, more to find
		_put_twins(pair)
	_put_prize()


## The same item on both sides of the arena, so nobody has better luck.
func _put_twins(pair: int) -> void:
	var item := _pick()
	for i in 2:
		_put_out.rpc(pair * 2 + i, item, Items.uses(item))


func _put_prize() -> void:
	if game.arena.prize != "":
		_put_out.rpc(spots.size() - 1, game.arena.prize, Items.uses(game.arena.prize))


func _pick() -> String:
	var pool: Array[String] = Items.EVERYWHERE + game.arena.finds
	var total := 0.0
	for item in pool:
		total += Items.CHANCE.get(item, 1.0)
	var roll := randf() * total
	for item in pool:
		roll -= Items.CHANCE.get(item, 1.0)
		if roll <= 0.0:
			return item
	return pool[-1]


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not game.round_active or spots.is_empty():
		return
	if not trying.is_empty():
		for i in trying.size():
			if spots[i].item == "" and _now() > spots[i].due:
				_put_out.rpc(i, trying[i], Items.uses(trying[i]))
		return
	if spots[-1].item == "" and _now() > spots[-1].due:
		_put_prize()
	if spots.any(func(s: ItemSpot) -> bool: return not s.prize and s.item != ""):
		_pair_due = _now() + _wait()
	elif _now() > _pair_due and not game.arena.item_pairs.is_empty():
		_put_twins(randi_range(0, game.arena.item_pairs.size() - 1))


func _wait() -> float:
	return 2.0 if not trying.is_empty() else 6.0 if game.training else COMES_BACK


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


@rpc("any_peer", "call_local", "reliable")
func request_item(spot: int) -> void:
	if multiplayer.is_server():
		server_take(game._sender(), spot)


## What you already held stays behind, with whatever is left in it.
func server_take(id: int, i: int) -> void:
	var p: Player = game.players.get(id)
	if p == null or not p.can_act() or i < 0 or i >= spots.size() or spots[i].item == "":
		return
	if p.global_position.distance_to(spots[i].global_position) < Player.SWAP_RANGE + 1.0:
		spots[i].due = _now() + _wait()
		_taken.rpc(id, i, spots[i].item, spots[i].left, p.item, p.item_left)


@rpc("any_peer", "call_local", "reliable")
func request_use(target: Vector3) -> void:
	if multiplayer.is_server():
		server_use(game._sender(), target)


func server_use(id: int, target: Vector3) -> void:
	var p: Player = game.players.get(id)
	if p == null or not p.can_act() or not p.can_use_item() or not target.is_finite() or _now() < _next_use.get(id, 0.0):
		return
	var item := p.item
	var data: Dictionary = Items.DATA[item]
	if item == "tome" and not (p.tome_open and p.tome_read >= PAGES):
		_next_use[id] = _now() + 0.3
		_page.rpc(id, not p.tome_open, p.tome_read, p.tome_rune if p.tome_rune != "" else Cauldron.RUNES.pick_random(), true)
		return
	_next_use[id] = _now() + data.get("every", 0.4)
	p.cloak_time = 0.0
	var from := p.item_position()
	var skill := p.tome_skill / PAGES  # gone once the tome is
	_used.rpc(id, p.item_left - 1)
	match item:
		"potion":
			p.health = minf(100.0, p.health + data.amount)
		"moonwater":
			p.mana = 100.0
		"mushroom":
			p.small_time = data.duration
		"seed":
			game.crew.server_plant(p, target)
		"tome":
			server_open_void(id, target, lerpf(0.8, 1.25, skill))  # never enough to kill a healthy mage
		_:
			if from.is_equal_approx(target):
				target = from - p.basis.z
			if item == "kebab":  # straight out of your mouth
				from = p.global_position + Player.HEAD - p.basis.z * 0.5
				p.health = minf(100.0, p.health + data.amount)
			game.server_shoot(id, data.shot, from, target, 0.0)


## Boots: the mage has jumped off thin air already; this uses up a rune.
@rpc("any_peer", "call_local", "reliable")
func request_hop() -> void:
	if multiplayer.is_server():
		server_hop(game._sender())


func server_hop(id: int) -> void:
	var p: Player = game.players.get(id)
	if p and p.can_act() and p.item == "boots":
		_used.rpc(id, p.item_left - 1)


@rpc("any_peer", "call_local", "reliable")
func request_rune(accuracy: float) -> void:
	if multiplayer.is_server():
		server_rune(game._sender(), accuracy)


## A rune drawn from the tome. A good one turns the page, a bad one (0) turns it back.
func server_rune(id: int, accuracy: float) -> void:
	var p: Player = game.players.get(id)
	if p == null or not p.can_act() or p.item != "tome" or not p.tome_open or p.tome_read >= PAGES:
		return
	var good := accuracy > 0.0
	if good:
		p.tome_skill += minf(accuracy, 1.0)
	elif p.tome_read > 0:
		p.tome_skill *= 1.0 - 1.0 / p.tome_read
	var next := p.tome_rune
	while next == p.tome_rune:
		next = Cauldron.RUNES.pick_random()
	_page.rpc(id, true, p.tome_read + 1 if good else maxi(0, p.tome_read - 1), next, good)


## The hole hangs where it opened, drags everyone else in, and bursts. Walls stop the burst, not the pull.
func server_open_void(caster: int, where: Vector3, power: float) -> void:
	var data: Dictionary = Items.DATA.tome
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.2, where + Vector3.DOWN * 2.0, 1))
	var centre: Vector3 = ground.position + Vector3.UP * 1.7 if ground else where
	_void_opens.rpc(centre)
	var now := _round
	var ends := _now() + float(data.pulls)
	while _now() < ends:
		await get_tree().create_timer(0.1).timeout
		if now != _round or not game.round_active:
			return
		for foe in game.foes_of(caster):
			var way := (centre - foe.global_position) * Vector3(1, 0, 1)
			var away := way.length()
			if away < data.reach and away > 0.6 and foe.armor_time <= 0.0:
				# At the rim you can still walk out of it; close by you cannot.
				game._push.rpc(foe.peer_id, way / away * lerpf(3.6, 1.0, away / data.reach) * minf(1.0, away / 1.5))
	game.keeper.smash(centre, data.splash)
	game.server_kill_plants(centre, centre, data.splash, caster, "tome")
	for foe in game.foes_of(caster):
		var off := foe.distance_to_segment(centre, centre + Vector3.DOWN * 1.2)
		if off < data.splash and game._open_between(centre, foe.chest_position()):
			var out := ((foe.global_position - centre) * Vector3(1, 0, 1)).normalized()
			game._push.rpc(foe.peer_id, out * 9.0 + Vector3.UP * 6.0)
			game._server_damage(foe, data.damage * power * lerpf(1.0, 0.4, clampf(off / data.splash, 0.0, 1.0)), false, game.players.get(caster), true)


## Moonstone: where it lands, a piece of the moon comes down a moment later.
func server_call_moon(caster: int, where: Vector3) -> void:
	var data: Dictionary = Items.SHOTS.moonstone
	var down := PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.3, where + Vector3.DOWN * 30.0, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(down)
	if ground:
		where = ground.position
	_moon_falls.rpc(where)
	var now := _round
	await get_tree().create_timer(data.falls).timeout
	if now != _round or not game.round_active:
		return
	game.keeper.smash(where, data.splash * 0.6)
	game.server_kill_plants(where, where, data.splash, caster, "moonstone")
	for foe in game.foes_of(caster):
		var away := foe.distance_to_segment(where, where + Vector3.UP * 2.0)
		if away < data.splash:
			game._push.rpc(foe.peer_id, ((foe.global_position - where) * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 4.0)
			game._server_damage(foe, data.damage * lerpf(1.0, 0.4, clampf(away / data.splash, 0.0, 1.0)), false, game.players.get(caster), true)


# --- Every machine ---

@rpc("authority", "call_local", "reliable")
func _put_out(i: int, item: String, left: int) -> void:
	if i < spots.size():
		spots[i].hold(item, left)


@rpc("authority", "call_local", "reliable")
func _taken(id: int, i: int, item: String, left: int, old: String, old_left: int) -> void:
	var p: Player = game.players.get(id)
	if p == null or i >= spots.size():
		return
	spots[i].hold(old, old_left)
	p.hold_item(item, left)
	game.sounds.play_at("pickup", p.chest_position(), -4.0)


@rpc("authority", "call_local", "reliable")
func _used(id: int, left: int) -> void:
	var p: Player = game.players.get(id)
	if p == null:
		return
	var item := p.item
	var hand := p.item_position()
	var color: Color = Items.DATA[item].color
	if item != "boots":
		p.model.use_item(item)
	if item == "boots":
		var feet := p.global_position + Vector3.UP * 0.1
		p.model.hop()
		Effects.shockwave(game.effects, feet, color, 1.1)
		game.sounds.play_at("hop", feet)
	elif item == "tome":
		Effects.burst(game.effects, hand, color, 1.2)
		game.sounds.play_at("page", hand)
	elif item == "pistol":
		Effects.burst(game.effects, hand - p.basis.z * 0.5, Color(1.0, 0.75, 0.3), 0.3)
	elif not Items.DATA[item].has("shot"):
		Effects.burst(game.effects, p.chest_position(), color, 1.0)
		game.sounds.play_at("drink", p.chest_position())
	p.hold_item(item if left > 0 else "", left)
	if left <= 0 and item in ["pistol", "boots"]:  # spent: it falls to dust
		Effects.burst(game.effects, hand, color, 0.6)
		game.sounds.play_at("smash", hand, -8.0)


@rpc("authority", "call_local", "reliable")
func _moon_falls(where: Vector3) -> void:
	var data: Dictionary = Items.SHOTS.moonstone
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.95
	mesh.outer_radius = 1.0
	ring.mesh = mesh
	ring.material_override = Effects.glow(data.color, 0.8)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(ring)
	ring.global_position = where + Vector3.UP * 0.08
	ring.scale = Vector3(data.splash, 1.0, data.splash)
	var moon := Node3D.new()
	Items.build(moon, "moonstone")
	game.effects.add_child(moon)
	moon.scale = Vector3.ONE * 8.0
	moon.global_position = where + Vector3(6, 26, 0)
	var fall := moon.create_tween().set_parallel()
	fall.tween_property(moon, "global_position", where + Vector3.UP * 0.4, data.falls).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(moon, "rotation", Vector3(3, 2, 0), data.falls)
	fall.chain().tween_callback(func() -> void:
		Effects.shockwave(game.effects, where, data.color, data.splash)
		Effects.burst(game.effects, where + Vector3.UP * 0.6, data.color, 2.2)
		game.sounds.play_at("boom", where)
		ring.queue_free()
		moon.queue_free())


## A tome opens, shuts or turns a page.
@rpc("authority", "call_local", "reliable")
func _page(id: int, open: bool, read: int, rune: String, good: bool) -> void:
	var p: Player = game.players.get(id)
	if p == null or p.item != "tome" or not rune in Cauldron.RUNES:
		return
	var further := read > p.tome_read
	p.read_tome(open, read, rune)
	var hand := p.item_position()
	game.sounds.play_at("page", hand)
	if not good:
		Effects.burst(game.effects, hand, Color(0.4, 0.38, 0.45), 0.4)
	elif further:
		game.sounds.play_at("ready" if read >= PAGES else "brew", hand)
		Effects.burst(game.effects, hand, Items.DATA.tome.color, 0.5 + 0.2 * read)


@rpc("authority", "call_local", "reliable")
func _void_opens(where: Vector3) -> void:
	var data: Dictionary = Items.DATA.tome
	var hole := BlackHole.new()
	game.effects.add_child(hole)
	hole.global_position = where
	hole.scale = Vector3.ONE * 0.05
	var dust := CPUParticles3D.new()  # bits of the world falling in
	dust.mesh = BoxMesh.new()
	dust.mesh.size = Vector3.ONE * 0.12
	dust.mesh.material = Effects.glow(data.color)
	dust.amount = 70
	dust.lifetime = 0.8
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	dust.emission_sphere_radius = data.splash
	dust.gravity = Vector3.ZERO
	dust.radial_accel_min = -18.0
	dust.radial_accel_max = -14.0
	dust.tangential_accel_min = 4.0
	dust.tangential_accel_max = 7.0
	game.effects.add_child(dust)
	dust.global_position = where
	var light := OmniLight3D.new()
	light.light_color = data.color
	light.light_energy = 5.0
	light.omni_range = data.splash * 2.0
	dust.add_child(light)
	game.sounds.play_at("void", where)
	var life := hole.create_tween()
	life.tween_property(hole, "scale", Vector3.ONE * 1.5, data.pulls * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	life.tween_property(hole, "scale", Vector3.ONE * 0.05, data.pulls * 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	life.tween_callback(func() -> void:
		Effects.burst(game.effects, where, data.color, data.splash * 0.75)
		Effects.burst(game.effects, where, Color(1.0, 0.7, 0.35), 2.0)
		Effects.shockwave(game.effects, where + Vector3.DOWN * 1.6, data.color, data.splash)
		game.sounds.play_at("boom", where)
		dust.queue_free()
		hole.queue_free())
