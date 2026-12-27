class_name Footprints
extends Node
## The burning footsteps of Hotfoot. Everyone sees them; only the server burns with them.

const EVERY := 0.8  # metres between two of them
const BURN_EVERY := 0.5

var game: Game
var prints: Array[Dictionary] = []
var made := 0
var _last := {}  # who -> where they last left one
var _scorched := {}  # who -> when they can burn again


func clear() -> void:
	prints.clear()
	_last.clear()
	_scorched.clear()


func _physics_process(delta: float) -> void:
	for i in range(prints.size() - 1, -1, -1):
		prints[i].left -= delta
		if prints[i].left <= 0.0:
			_go_out(prints[i].flame)
			prints.remove_at(i)
	if not game.round_active or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	for p: Player in game.players.values():
		if p.hot_time <= 0.0:
			_last.erase(p.peer_id)
		elif not p.is_airborne() and (not _last.has(p.peer_id) or p.global_position.distance_to(_last[p.peer_id]) >= EVERY):
			_last[p.peer_id] = p.global_position
			_leave.rpc(p.peer_id, Vector3(p.global_position.x, p.ground_below(), p.global_position.z), p.hot_power)
	_burn()


func _burn() -> void:
	var data: Dictionary = Spells.DATA.hotfoot
	var now := Time.get_ticks_msec() / 1000.0
	for foe: Player in game.players.values():
		if foe.down or (foe is Pest and not (foe as Pest).solid()) or now < _scorched.get(foe.peer_id, 0.0):
			continue
		for mark in prints:
			var gap: Vector3 = foe.global_position - mark.where
			if mark.by != foe.peer_id and (foe is Pest or not game.crew.on) and absf(gap.y) < 0.5 and Vector2(gap.x, gap.z).length() < data.radius:
				_scorched[foe.peer_id] = now + BURN_EVERY
				game._server_damage(foe, data.damage * BURN_EVERY * mark.power, mark.power > 1.25, game.players.get(mark.by), true)
				break
		if not game.round_active:
			return  # that was the last of them


@rpc("authority", "call_local", "reliable")
func _leave(by: int, where: Vector3, power: float) -> void:
	made += 1
	var flame := SpellLooks.footprint(made % 2 == 0, made % 3 == 0)
	game.effects.add_child(flame)
	flame.global_position = where
	var p: Player = game.players.get(by)
	if p:
		flame.rotation.y = p.rotation.y
	prints.append({"by": by, "where": where, "power": power, "left": Spells.DATA.hotfoot.lasts, "flame": flame})


func _go_out(flame: Node3D) -> void:
	if not is_instance_valid(flame):
		return
	for part in flame.get_children():
		if part is CPUParticles3D:
			part.emitting = false
		else:
			part.hide()
	flame.create_tween().tween_callback(flame.queue_free).set_delay(0.8)
