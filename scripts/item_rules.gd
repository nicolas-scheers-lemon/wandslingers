class_name ItemRules
extends Node3D
## Puts items out in the arena, hands them to mages and makes them work. The server decides; the
## functions at the bottom run on every machine. What there is to find is in items.gd.

const COMES_BACK := 20.0  # seconds until a new item appears where one was taken
const SMALL := 0.45  # how big the mushroom leaves you

var game: Game
var spots: Array[ItemSpot] = []
var _next_use := {}  # who -> when they may use an item again
var _round := 0  # so a moon called down in one round does not land in the next


## Every machine makes the same spots when it builds the arena.
func lay_out(arena: Arena) -> void:
	clear()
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

## The same item on both sides of the arena, so nobody starts with better luck.
func server_stock() -> void:
	_next_use.clear()
	var pool := _pool()
	pool.shuffle()
	for i in spots.size():
		var item: String = game.arena.prize if spots[i].prize else pool[i / 2 % pool.size()]
		_put_out.rpc(i, item, Items.uses(item))


func _pool() -> Array[String]:
	return Items.EVERYWHERE + game.arena.finds


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not game.round_active:
		return
	for i in spots.size():
		if spots[i].item == "" and _now() > spots[i].due:
			var item: String = game.arena.prize if spots[i].prize else _pool().pick_random()
			_put_out.rpc(i, item, Items.uses(item))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


@rpc("any_peer", "call_local", "reliable")
func request_item(spot: int) -> void:
	if multiplayer.is_server():
		server_take(game._sender(), spot)


## What you already held stays behind, with whatever is left in it.
func server_take(id: int, i: int) -> void:
	var p: Player = game.players.get(id)
	if p == null or not game.round_active or i < 0 or i >= spots.size() or spots[i].item == "":
		return
	if p.global_position.distance_to(spots[i].global_position) < Player.SWAP_RANGE + 1.0:
		spots[i].due = _now() + (4.0 if game.training else COMES_BACK)
		_taken.rpc(id, i, spots[i].item, spots[i].left, p.item, p.item_left)


@rpc("any_peer", "call_local", "reliable")
func request_use(target: Vector3) -> void:
	if multiplayer.is_server():
		server_use(game._sender(), target)


func server_use(id: int, target: Vector3) -> void:
	var p: Player = game.players.get(id)
	if p == null or not game.round_active or not p.can_use_item() or not target.is_finite() or _now() < _next_use.get(id, 0.0):
		return
	var item := p.item
	var data: Dictionary = Items.DATA[item]
	_next_use[id] = _now() + data.get("every", 0.4)
	p.cloak_time = 0.0
	var from := p.item_position()
	_used.rpc(id, p.item_left - 1)
	match item:
		"potion":
			p.health = minf(100.0, p.health + data.amount)
		"moonwater":
			p.mana = 100.0
		"mushroom":
			p.small_time = data.duration
		_:
			if from.is_equal_approx(target):
				target = from - p.basis.z
			game.server_shoot(id, data.shot, from, target, 0.0)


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
	for foe in game.foes_of(caster):
		var away := foe.distance_to_segment(where, where + Vector3.UP * 2.0)
		if away < data.splash:
			game._push.rpc(foe.peer_id, ((foe.global_position - where) * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 4.0)
			game._server_damage(foe, data.damage * lerpf(1.0, 0.4, clampf(away / data.splash, 0.0, 1.0)))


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
	p.model.use_item(item)
	if item == "pistol":
		Effects.burst(game.effects, hand - p.basis.z * 0.5, Color(1.0, 0.75, 0.3), 0.3)
	elif not Items.DATA[item].has("shot"):
		Effects.burst(game.effects, p.chest_position(), color, 1.0)
		game.sounds.play_at("drink", p.chest_position())
	p.hold_item(item if left > 0 else "", left)
	if left <= 0 and item == "pistol":  # spent: it falls to dust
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
