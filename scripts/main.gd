class_name Game
extends Node3D
## Connection, rounds and rules. You start in the lair (see enter_lair). The host is the server: it decides mana, hits and score.

const BOT_ID := 2
const WINS_NEEDED := 3
const MANA_REGEN := 12.0
const CAST_COOLDOWN := 0.3
const SPLASH_SHARE := 0.5  # what a landing right beside a mage does, compared with a hit
## A click with no spell ready. "every" is the seconds in between.
const SLAP := {"damage": 6.0, "reach": 2.1, "knock": 7.0, "every": 0.6}
const GUST_EVERY := 0.6  # seconds between two shoves of a whirlwind
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ARENAS: Array[Dictionary] = [
	{"name": "Moon Ring", "scene": preload("res://scenes/arena.tscn")},
	{"name": "Witchwood", "scene": preload("res://scenes/witchwood.tscn")},
	{"name": "High Moon", "scene": preload("res://scenes/high_moon.tscn")},
	{"name": "Wizard's Lair", "scene": preload("res://scenes/lair.tscn")},
]
const LAIR := 3  # the last arena is home, not a place to duel
## Coins. Online duels pay double.
const ROUND_COINS := 15
const WIN_COINS := 40
const LOSS_COINS := 10
const DUMMY_COINS := 3

## Three of these are put out each round. Remove a name to leave that wand out of the game.
var wand_pool: Array = ["fire", "ice", "zap", "earth", "wind", "shadow"]
var port := 7777
var players := {}  # peer id -> Player
var scores := {}  # peer id -> rounds won
var round_active := false
var match_over := false

var stands: Array[WandStand] = []
var arena_choice := 0  # for online duels; the host's choice counts
var in_lair := false
var training := false  # all six wands on stands, dummies, and nobody dies
var profile := Profile.new()

var _arena_shown := LAIR
var _loadouts := {}  # server only: peer id -> the wands they brought
var _nav_ready := -1  # arena the bot's walking map was made for

var _projectiles := {}
var _zones := {}
var _next_zone := 0
var _next_projectile := 0
var _last_cast := {}
var _next_slap := {}
var _next_gust := {}  # who -> when a whirlwind may shove them again
var _gates: Array[Dictionary] = []  # the ways out after a duel
var _leaps := {}  # who -> how a Frog Leap will land
var _session := 0  # bumped on leave/restart so stale timers do nothing

@onready var hud: Hud = $HUD
@onready var arena: Arena = $Arena
@onready var keeper: LairKeeper = LairKeeper.new()
@onready var items: ItemRules = ItemRules.new()
@onready var effects: Node3D = $Effects
@onready var sounds: Sounds = $Sounds


func _ready() -> void:
	_setup_input()
	keeper.game = self
	add_child(keeper)
	items.game = self
	items.name = "Items"  # the same on every machine, or they could not call each other
	add_child(items)
	hud.leave_pressed.connect(leave.bind(""))
	multiplayer.connected_to_server.connect(func() -> void: _arrive.rpc_id(1, profile.loadout, profile.outfit))
	# Deferred: replacing the connection while the engine is still handling its signal crashes it.
	multiplayer.peer_disconnected.connect(func(_id: int) -> void: leave("Your opponent left."), CONNECT_DEFERRED)
	multiplayer.connection_failed.connect(func() -> void: leave("Could not connect."), CONNECT_DEFERRED)
	multiplayer.server_disconnected.connect(func() -> void: leave("The host left."), CONNECT_DEFERRED)
	enter_lair()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--arena="):
			choose_arena(clampi(int(arg.trim_prefix("--arena=")), 0, LAIR - 1))
		elif arg == "--test-wands":
			test_wands()
		elif arg == "--host":
			host()
		elif arg == "--practice":
			practice()
		elif arg.begins_with("--join="):
			join(arg.trim_prefix("--join="))


## Physical keys, so WASD sits in the same place on AZERTY (ZQSD) and other layouts.
func _setup_input() -> void:
	var keys := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "rematch": KEY_R, "swap": KEY_E, "dummy": KEY_T, "switch": KEY_Q, "slot1": KEY_1, "slot2": KEY_2, "home": KEY_B}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action, event)


func set_mouse_captured(captured: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	hud.set_paused(not captured)


# --- The lair ---

## Home: where the game starts and where every duel ends. You are alone here, with the dummies.
func enter_lair(message := "") -> void:
	_session += 1
	_clear_world()
	in_lair = true
	training = true
	round_active = true
	match_over = false
	scores.clear()
	_last_cast.clear()
	_next_gust.clear()
	_leaps.clear()
	_gates.clear()
	_show_arena(LAIR)
	items.clear()
	_place_stands(arena.test_stands)
	var wands := Profile.PRICES.keys()
	for i in stands.size():
		stands[i].hold(wands[i])
	_make_nav()
	_add_mage(1, true, false, 0, profile.outfit)
	players[1].reset_to(arena.spawns[0], 0.0)
	players[1].equip(profile.loadout)
	var posts: Array[Vector3] = (arena as Lair).dummies
	for i in posts.size():
		_add_mage(BOT_ID + i, false, true, 2)
		_make_dummy(players[BOT_ID + i], posts[i])
	hud.show_game()
	set_mouse_captured(true)
	keeper.open()
	hud.show_letter(message)


## What each portal does; see PORTALS in lair.gd.
func enter_portal(to: String) -> void:
	sounds.play("portal", -5.0)
	if to == "online":
		if keeper.slate.address == "" or is_hosting():
			keeper.slate.open()
		else:
			join(keeper.slate.address)
		return
	stop_hosting()
	if to == "training":
		test_wands()
	else:
		practice(int(to.trim_prefix("duel ")))


func _add_mage(id: int, local: bool, bot: bool, look: int, outfit := {}) -> void:
	var mage: Player = PLAYER_SCENE.instantiate()
	mage.setup(self, id, local, bot, look, outfit)
	players[id] = mage
	$Players.add_child(mage)


func _make_dummy(mage: Player, post: Vector3) -> void:
	mage.passive = true
	mage.post = post
	mage.home = post
	mage.reset_to(post, PI)


# --- Connecting ---

func is_hosting() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server()


## Opens the door for a friend. You stay in the lair until they arrive.
func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, 1) != OK:
		hud.show_letter("Another game on this computer is already waiting.")
		return
	multiplayer.multiplayer_peer = peer
	var addresses := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			addresses.append(a)
	keeper.slate.mine = addresses
	set_mouse_captured(true)


func stop_hosting() -> void:
	if is_hosting():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func join(address: String) -> void:
	stop_hosting()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), port) != OK:
		hud.show_letter("There is nobody at that address.")
		return
	_session += 1
	_clear_world()
	in_lair = false
	round_active = false
	$MenuCamera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	multiplayer.multiplayer_peer = peer
	hud.show_waiting()


## The guest says which wands and clothes they brought; then the duel can start.
@rpc("any_peer", "call_remote", "reliable")
func _arrive(wands: Array, outfit: Dictionary) -> void:
	if is_hosting() and in_lair:
		_loadouts = {1: profile.loadout.duplicate(), multiplayer.get_remote_sender_id(): Profile.clean_loadout(wands)}
		var guest := multiplayer.get_remote_sender_id()
		_start_match.rpc([1, guest], false, arena_choice, false, {1: profile.outfit, guest: Outfits.clean(outfit)})
		_server_new_round()


## Against the bot, which brings a wand of its own if you do.
func practice(where := arena_choice) -> void:
	stop_hosting()
	var brought := profile.loadout.any(func(w: String) -> bool: return w != "")
	_loadouts = {1: profile.loadout.duplicate(), BOT_ID: [wand_pool.pick_random() if brought else "", ""]}
	var dressed := {}
	for kind in Outfits.KINDS:
		if randf() < 0.5:
			dressed[kind] = Outfits.of_kind(kind).pick_random()
	_start_match([1, BOT_ID], true, where, false, {1: profile.outfit, BOT_ID: dressed})
	_server_new_round()


## Witchwood without scores: all six wands and one dummy.
func test_wands() -> void:
	_loadouts = {1: profile.loadout.duplicate()}
	_start_match([1, BOT_ID], true, 1, true, {1: profile.outfit})
	_server_new_round()


func choose_arena(index: int) -> void:
	arena_choice = index


func _show_arena(index: int) -> void:
	if index == _arena_shown:
		return
	_arena_shown = index
	remove_child(arena)
	arena.queue_free()
	arena = ARENAS[index].scene.instantiate()
	add_child(arena)
	sounds.play_music(arena.tune)
	_place_stands(arena.stands)


func _place_stands(places: Array[Vector3]) -> void:
	for stand in stands:
		stand.queue_free()
	stands.clear()
	for where in places:
		var stand := WandStand.new()
		stand.position = where
		stand.lift = 0.65 if _arena_shown == 1 and where == Vector3.ZERO else 0.0
		add_child(stand)
		stands.append(stand)


## Works out where the bot can walk, from the arena's solid parts.
func _make_nav() -> void:
	if _nav_ready == _arena_shown:
		return
	_nav_ready = _arena_shown
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 42.0
	mesh.filter_baking_aabb = AABB(Vector3(-arena.radius, arena.floor_y - 0.5, -arena.radius), Vector3(arena.radius * 2.0, 5.5 - arena.floor_y, arena.radius * 2.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var region := get_node_or_null("Nav") as NavigationRegion3D
	if region == null:
		region = NavigationRegion3D.new()
		region.name = "Nav"
		add_child(region)
	region.navigation_mesh = mesh


## Testing mode: the dummy stands still, or fights back with a random wand.
func _toggle_dummy() -> void:
	var dummy := opponent_of(multiplayer.get_unique_id())
	if dummy == null:
		return
	dummy.passive = not dummy.passive
	dummy.equip(["", ""])
	dummy.take_wand("" if dummy.passive else wand_pool.pick_random())


func leave(message: String) -> void:
	# Losing the host raises two signals; the first one has already cleaned up.
	if message != "" and not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	enter_lair(message)


func _clear_world() -> void:
	for p: Player in players.values():
		p.name = "leaving"
		p.queue_free()
	players.clear()
	for child in effects.get_children():
		child.queue_free()
	_projectiles.clear()
	_zones.clear()


@rpc("authority", "call_local", "reliable")
func _start_match(ids: Array, with_bot: bool, arena_index: int, test_mode: bool, outfits: Dictionary) -> void:
	_session += 1
	_clear_world()
	in_lair = false
	round_active = false
	training = test_mode
	_show_arena(arena_index)
	_place_stands(arena.test_stands if training else arena.stands)
	items.lay_out(arena)
	if with_bot:
		_make_nav()
	scores.clear()
	for i in ids.size():
		var id: int = ids[i]
		_add_mage(id, id == multiplayer.get_unique_id(), with_bot and id == BOT_ID, i, outfits.get(id, {}))
		scores[id] = 0
	if training:
		_make_dummy(players[BOT_ID], Vector3(0, 0, -8.5))
	hud.show_game()
	set_mouse_captured(true)


func local_player() -> Player:
	return players.get(multiplayer.get_unique_id())


## Everyone this mage can fight. The lair has several dummies, who only mind visitors on their floor.
func foes_of(id: int) -> Array[Player]:
	var out: Array[Player] = []
	var me: Player = players.get(id)
	for other: Player in players.values():
		if other == me or (me and me.is_bot and other.is_bot):
			continue
		if in_lair and me and absf(other.global_position.y - me.global_position.y) > 3.0:
			continue
		out.append(other)
	return out


## The one opponent in a duel; in the lair, the nearest dummy.
func opponent_of(id: int) -> Player:
	var me: Player = players.get(id)
	return nearest_foe(id, me.global_position if me else Vector3.ZERO)


func nearest_foe(id: int, where: Vector3) -> Player:
	var best: Player = null
	for foe in foes_of(id):
		if best == null or foe.global_position.distance_to(where) < best.global_position.distance_to(where):
			best = foe
	return best


## The foe closest to the middle of this mage's view.
func foe_ahead(caster: Player) -> Player:
	var best: Player = null
	var least := INF
	for foe in foes_of(caster.peer_id):
		var angle := (-caster.basis.z).angle_to((foe.global_position - caster.global_position) * Vector3(1, 0, 1))
		if angle < least:
			least = angle
			best = foe
	return best


# --- Rounds ---

func _server_new_round() -> void:
	_last_cast.clear()
	_next_gust.clear()
	_leaps.clear()
	_gates.clear()
	for p: Player in players.values():
		p.health = 100.0
		p.mana = 100.0
		p.shield = 0.0
		p.shield_time = 0.0
		for timer in Player.TIMERS:
			p.set(timer, 0.0)
	var wands := wand_pool.duplicate()
	if not training:
		wands.shuffle()
	_prepare_round.rpc(scores, wands.slice(0, stands.size()), _loadouts)
	items.server_stock()
	var session := _session
	await get_tree().create_timer(2.0).timeout
	if session == _session:
		_begin_round.rpc()


@rpc("authority", "call_local", "reliable")
func _prepare_round(new_scores: Dictionary, wands: Array, loadouts: Dictionary) -> void:
	scores = new_scores
	round_active = false
	match_over = false
	for child in effects.get_children():
		child.queue_free()
	_projectiles.clear()
	_zones.clear()
	var i := 0
	for p: Player in players.values():
		p.reset_to(p.post if training and p.is_bot else arena.spawns[i], PI * i)
		p.equip(loadouts.get(p.peer_id, []))
		i += 1
	for k in stands.size():
		stands[k].hold(wands[k])


@rpc("authority", "call_local", "reliable")
func _begin_round() -> void:
	round_active = true
	sounds.play("round_start", -6.0)
	if not training:
		for p: Player in players.values():
			Effects.shockwave(effects, p.global_position, Color(1.0, 0.75, 0.3), 2.2)


@rpc("authority", "call_local", "reliable")
func _end_round(winner: int, new_scores: Dictionary, final: bool) -> void:
	round_active = false
	scores = new_scores
	match_over = final
	var loser := opponent_of(winner)
	if loser:
		loser.create_tween().tween_property(loser.get_node("Model"), "rotation:x", PI / 2, 0.5)
	for p: Player in players.values():
		p.cancel_stroke()
	var won := winner == multiplayer.get_unique_id()
	sounds.play("win" if won else "lose", -5.0)
	var pay := ROUND_COINS if won else 0
	if final:
		keeper.refill()
		pay += WIN_COINS if won else LOSS_COINS
	earn(pay * (2 if multiplayer.multiplayer_peer is ENetMultiplayerPeer else 1))
	var hero: Player = players.get(winner)
	if hero:
		Effects.burst(effects, hero.global_position + Vector3.UP * 2.6, Color(1.0, 0.75, 0.25), 1.6 if final else 0.9)
	if final:
		_open_gates(loser)


## After the last round two portals open near you: one home, one for a rematch.
func _open_gates(loser: Player) -> void:
	var session := _session
	await get_tree().create_timer(1.3).timeout
	var me := local_player()
	if session != _session or not match_over or me == null:
		return
	if is_instance_valid(loser):  # up again, or they could not walk through one
		loser.create_tween().tween_property(loser.get_node("Model"), "rotation:x", 0.0, 0.4)
	var ways: Array[String] = ["home", "rematch"]
	for reach: float in [4.5, 3.4, 2.4]:
		for step in 12:
			if ways.is_empty():
				return
			var turn := me.rotation.y + deg_to_rad(28.0) * (1.0 if step % 2 == 0 else -1.0) + step / 2 * deg_to_rad(30.0) * (1.0 if step % 2 == 0 else -1.0)
			var out := Vector3(-sin(turn), 0, -cos(turn))
			var spot := me.global_position + out * reach
			var taken := _gates.any(func(g: Dictionary) -> bool: return g.where.distance_to(spot) < 2.9)
			if taken or not _open_between(me.chest_position(), spot + Vector3.UP + out * 0.9):
				continue
			var ground := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 1.5, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(ground)
			if hit.is_empty() or absf(hit.position.y - me.global_position.y) > 1.0:
				continue
			_open_gate(ways.pop_front(), hit.position, turn)
	# Nowhere to put them: up on a post, say. Then right here will do.
	for i in ways.size():
		_open_gate(ways[i], me.global_position - me.basis.z.rotated(Vector3.UP, 0.7 - i * 1.4) * 2.4, me.rotation.y + 0.7 - i * 1.4)


func _open_gate(to: String, where: Vector3, turn: float) -> void:
	var color := Color(0.6, 0.45, 1.0) if to == "home" else Color(1.0, 0.45, 0.2)
	var gate := arena._portal(effects, {"where": where, "turn": rad_to_deg(turn), "to": to, "color": color})
	gate.scale = Vector3.ONE * 0.05
	gate.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(gate, "scale", Vector3.ONE * 0.85, 0.5)
	_gates.append({"to": to, "where": where})
	sounds.play_at("portal", where + Vector3.UP)


func _walk_through_gates() -> void:
	var me := local_player()
	if not match_over or me == null:
		return
	for gate in _gates:
		if me.global_position.distance_to(gate.where) < 1.0:
			_gates.clear()
			sounds.play("portal", -5.0)
			if gate.to == "home":
				leave("")
			else:
				_request_rematch.rpc_id(1)
			return

func earn(coins: int) -> void:
	if coins > 0:
		profile.earn(coins)
		if local_player():
			Effects.coins(effects, local_player().chest_position(), coins)
		if in_lair:
			keeper._restock()
		sounds.play("coin", -5.0)


func _unhandled_input(event: InputEvent) -> void:
	if training and round_active and event.is_action_pressed("dummy"):
		_toggle_dummy()
	if match_over and event.is_action_pressed("rematch"):
		_request_rematch.rpc_id(1)
	elif match_over and event.is_action_pressed("home"):
		leave("")


@rpc("any_peer", "call_local", "reliable")
func _request_rematch() -> void:
	if multiplayer.is_server() and match_over:
		_session += 1
		for id: int in scores:
			scores[id] = 0
		_server_new_round()


# --- Rules (server only) ---

func _physics_process(delta: float) -> void:
	_walk_through_gates()
	if players.is_empty() or not multiplayer.is_server():
		return
	for p: Player in players.values():
		if round_active:
			p.mana = minf(100.0, p.mana + MANA_REGEN * delta * (4.0 if training else 1.0))
			if training:
				p.health = minf(100.0, p.health + 6.0 * delta)
		var timers := PackedFloat32Array()
		for timer in Player.TIMERS:
			p.set(timer, maxf(0.0, p.get(timer) - delta))
			timers.append(p.get(timer))
		if round_active and p.whirl_time > 0.0:
			_blow_away(p)
		if round_active and _leaps.has(p.peer_id):
			_watch_leap(p.peer_id)
		p.shield_time = maxf(0.0, p.shield_time - delta)
		if p.shield_time <= 0.0:
			p.shield = 0.0
		if not in_lair:
			_sync_stats.rpc(p.peer_id, p.health, p.mana, p.shield, timers)


@rpc("authority", "call_remote", "unreliable")
func _sync_stats(id: int, health: float, mana: float, shield: float, timers: PackedFloat32Array) -> void:
	var p: Player = players.get(id)
	if p:
		p.health = health
		p.mana = mana
		p.shield = shield
		for i in Player.TIMERS.size():
			p.set(Player.TIMERS[i], timers[i])


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


@rpc("any_peer", "call_local", "reliable")
func request_cast(spell: String, target: Vector3, accuracy: float) -> void:
	if multiplayer.is_server():
		server_cast(_sender(), spell, target, accuracy)


func server_cast(id: int, spell: String, target: Vector3, accuracy: float) -> void:
	var caster: Player = players.get(id)
	if caster == null or not round_active or not spell in Wands.spells(caster.wand):
		return
	if not target.is_finite() or not is_finite(accuracy):
		return
	var data: Dictionary = Spells.DATA[spell]
	var now := Time.get_ticks_msec() / 1000.0
	if data.has("lift") and caster.is_airborne():
		return
	if caster.mana < data.mana or now - _last_cast.get(id, -10.0) < CAST_COOLDOWN:
		return
	_last_cast[id] = now
	caster.mana -= data.mana
	caster.cloak_time = 0.0  # any spell gives you away
	accuracy = clampf(accuracy, 0.0, 1.0)
	var power := Spells.power(accuracy)
	var critical := Spells.is_critical(accuracy)
	var from := caster.hand_position()
	if data.has("speed"):
		if from.is_equal_approx(target):
			target = from - caster.basis.z
		server_shoot(id, spell, from, target, accuracy)
		return
	if data.has("zone"):
		_next_zone += 1
		var place: Vector3 = caster.global_position - caster.basis.z * data.get("ahead", 0.0)
		place.y = caster.ground_below()
		_spawn_zone.rpc(_next_zone, id, spell, place, caster.rotation.y, power)
		return
	match spell:
		"lightning":
			var to: Vector3 = from + (target - from).normalized() * data.range
			var query := PhysicsRayQueryParameters3D.create(from, to, 1)
			var wall := get_world_3d().direct_space_state.intersect_ray(query)
			if wall:
				to = wall.position
			var enemy: Player = null
			for foe in foes_of(id):
				if foe.distance_to_segment(from, to) < 0.35 and (enemy == null or from.distance_to(foe.chest_position()) < from.distance_to(enemy.chest_position())):
					enemy = foe
			if enemy:
				to = enemy.chest_position()
			_show_bolt.rpc(from, to)
			keeper.smash(to, 0.8)
			if enemy:
				_server_damage(enemy, data.damage * power, critical)
		"shield":
			caster.shield = data.absorb * power
			caster.shield_time = data.duration
			_show_burst.rpc(caster.chest_position(), spell, 1.2)
		"skate":
			caster.haste_time = data.duration * power
			caster.slow_time = 0.0  # skating shakes off the chill
			_show_burst.rpc(caster.global_position, spell, 1.0)
		"stone_skin":
			caster.armor_time = data.duration * power
			_show_burst.rpc(caster.chest_position(), spell, 1.0)
		"rune_shield":
			caster.rune_time = data.duration * power
			_show_burst.rpc(caster.chest_position(), spell, 1.2)
		"whirlwind":
			caster.whirl_time = data.duration * power
			_show_burst.rpc(caster.chest_position(), spell, 1.2)
		"cloak":
			_show_burst.rpc(caster.chest_position(), spell, 1.1)
			caster.cloak_time = data.duration * power
		"quake":
			_show_quake.rpc(caster.global_position)
			keeper.smash(caster.global_position, data.radius)
			for enemy in foes_of(id):
				# Jumping over the shockwave, standing well above or below it, or stone skin avoids it.
				if enemy.global_position.distance_to(caster.global_position) < data.radius \
						and absf(enemy.global_position.y - caster.global_position.y) < 2.0 and not enemy.is_airborne() and enemy.armor_time <= 0.0:
					enemy.slow_time = maxf(enemy.slow_time, data.slow * power)
					_push.rpc(enemy.peer_id, Vector3.UP * 5.5)
					_server_damage(enemy, data.damage * power, critical)
		"swap":
			var enemy := foe_ahead(caster)
			if enemy:
				_trade_places.rpc(id, enemy.global_position, enemy.peer_id, caster.global_position)
		"heal":
			caster.health = minf(100.0, caster.health + data.amount * power)
			_show_burst.rpc(caster.chest_position(), spell, 1.0)
		"leap":
			_leaps[id] = {"power": power, "critical": critical, "aloft": false, "until": now + 4.0}
			_show_burst.rpc(caster.global_position, spell, 0.7)
			_push.rpc(id, Vector3.UP * data.lift)
		"blink":
			var step: Vector3 = (target - caster.global_position).limit_length(Spells.blink_distance(accuracy))
			_do_blink.rpc(id, caster.global_position + step)


@rpc("any_peer", "call_local", "reliable")
func request_slap() -> void:
	if multiplayer.is_server():
		server_slap(_sender())


## Hits whoever stands closest in front of you, within arm's length.
func server_slap(id: int) -> void:
	var p: Player = players.get(id)
	var now := Time.get_ticks_msec() / 1000.0
	if p == null or not round_active or now < _next_slap.get(id, 0.0):
		return
	_next_slap[id] = now + SLAP.every
	p.cloak_time = 0.0
	var ahead := -p.global_basis.z
	var target: Player = null
	var least: float = SLAP.reach
	for foe in foes_of(id):
		var gap := foe.global_position - p.global_position
		var flat := gap * Vector3(1, 0, 1)
		if flat.length() < least and absf(gap.y) < 1.4 and (flat.length() < 0.3 or flat.normalized().dot(ahead) > 0.5) \
				and _open_between(p.chest_position(), foe.chest_position()):
			target = foe
			least = flat.length()
	_show_slap.rpc(id, target.peer_id if target else 0)
	keeper.smash(p.global_position + ahead * 1.1 + Vector3.UP * 0.4, 0.7)
	if target:
		if target.armor_time <= 0.0:
			_push.rpc(target.peer_id, ahead * SLAP.knock + Vector3.UP * 1.5)
		_server_damage(target, SLAP.damage)


func server_shoot(id: int, shot: String, from: Vector3, target: Vector3, accuracy: float) -> void:
	_next_projectile += 1
	_spawn_projectile.rpc(_next_projectile, id, shot, from, _launch(shot, from, target), accuracy)


## Starting velocity for a shot. Arcing ones are thrown high enough to come down on the target.
func _launch(spell: String, from: Vector3, target: Vector3) -> Vector3:
	var data := Items.shot(spell)
	if not data.has("gravity"):
		return (target - from).normalized() * data.speed
	var flight := clampf(from.distance_to(target) / data.speed, 0.05, 2.0)
	var aim := from + (target - from).limit_length(data.speed * 2.0)
	return (aim - from) / flight + Vector3.UP * data.gravity * flight * 0.5


## Frog Leap: the ground shakes a little where you come down.
func _watch_leap(id: int) -> void:
	var leap: Dictionary = _leaps[id]
	var p: Player = players[id]
	if p.is_airborne():
		leap.aloft = true
	elif leap.aloft:
		_leaps.erase(id)
		var data: Dictionary = Spells.DATA.leap
		var where := p.global_position
		_show_landing.rpc(where)
		keeper.smash(where, data.splash * 0.6)
		for foe in foes_of(id):
			var near: float = 1.0 - maxf(0.0, foe.distance_to_segment(where, where)) / data.splash
			if near > 0.0 and _open_between(where + Vector3.UP * 0.5, foe.chest_position()):
				_server_damage(foe, data.damage * leap.power * near, leap.critical)
	if Time.get_ticks_msec() / 1000.0 > leap.until:
		_leaps.erase(id)


## Whirlwind: anyone who comes close is shoved off, unless they wear stone skin.
func _blow_away(caster: Player) -> void:
	var data: Dictionary = Spells.DATA.whirlwind
	var now := Time.get_ticks_msec() / 1000.0
	for foe in foes_of(caster.peer_id):
		var gap := foe.global_position - caster.global_position
		if gap.length() > data.reach or foe.armor_time > 0.0 or now < _next_gust.get(foe.peer_id, 0.0):
			continue
		_next_gust[foe.peer_id] = now + GUST_EVERY
		gap.y = 0.0
		var away := gap.normalized() if gap.length() > 0.01 else -caster.basis.z
		_show_burst.rpc(foe.chest_position(), "whirlwind", 0.8)
		_push.rpc(foe.peer_id, away * data.knock + Vector3.UP * 3.0)


## Rune Shield: the shot flies back at whoever cast it.
func server_deflect(projectile: Projectile, by: Player) -> void:
	var from := projectile.global_position
	var owner_mage: Player = players.get(projectile.caster)
	if owner_mage:
		_deflect_projectile.rpc(projectile.id, by.peer_id, from, _launch(projectile.spell, from, owner_mage.chest_position()))


## The stand holding a wand within reach, or -1.
func stand_near(where: Vector3, reach: float) -> int:
	var i := nearest_wand(where)
	return i if i >= 0 and stands[i].global_position.distance_to(where) < reach else -1


func nearest_wand(where: Vector3) -> int:
	var best := -1
	for i in stands.size():
		if stands[i].wand != "" and (best < 0 or stands[i].global_position.distance_to(where) < stands[best].global_position.distance_to(where)):
			best = i
	return best


@rpc("any_peer", "call_local", "reliable")
func request_wand(stand: int) -> void:
	if multiplayer.is_server():
		server_take_wand(_sender(), stand)


## Fills an empty slot, or swaps with the wand in hand, which is left behind for the other mage.
func server_take_wand(id: int, stand: int) -> void:
	var p: Player = players.get(id)
	if p == null or not round_active or stand < 0 or stand >= stands.size() or stands[stand].wand == "" or stands[stand].wand in p.slots:
		return
	# A little slack for network delay.
	if p.global_position.distance_to(stands[stand].global_position) < Player.SWAP_RANGE + 1.0:
		var into := p.slot if p.wand == "" or not "" in p.slots else p.slots.find("")
		# When testing, the stands never run out.
		_wand_taken.rpc(id, stand, stands[stand].wand, stands[stand].wand if training else p.slots[into], into)


@rpc("any_peer", "call_local", "reliable")
func request_slot(slot: int) -> void:
	if multiplayer.is_server() and players.has(_sender()) and slot in [0, 1]:
		_switch_slot.rpc(_sender(), slot)


func server_remove_zone(id: int) -> void:
	if _zones.has(id):
		_remove_zone.rpc(id)


func server_burn_projectiles(owner_id: int, centre: Vector3, radius: float) -> void:
	for p in _projectiles.values():
		if is_instance_valid(p) and p.caster != owner_id and p.global_position.distance_to(centre) < radius:
			_show_burst.rpc(p.global_position, p.spell, 0.5)
			_remove_projectile.rpc(p.id)


func server_projectile_hit(projectile: Projectile, where: Vector3, direct: Player) -> void:
	var spell := projectile.spell
	var data := Items.shot(spell)
	var power := Spells.power(projectile.accuracy) if Spells.DATA.has(spell) else 1.0
	if data.has("falls"):
		_remove_projectile.rpc(projectile.id)
		_show_burst.rpc(where, spell, 0.5)
		items.server_call_moon(projectile.caster, where)
		return
	var owner_mage: Player = players.get(projectile.caster)
	var hurt := {}  # who -> how much
	if direct:
		hurt[direct] = data.damage * power
		if data.has("slow") and direct.shield <= 0.0:
			direct.slow_time = data.slow
		if data.has("knock") and direct.armor_time <= 0.0:
			var away := (projectile.velocity * Vector3(1, 0, 1)).normalized()
			_push.rpc(direct.peer_id, away * data.knock * sqrt(power) + Vector3.UP * minf(3.0, data.knock))
		if data.has("pull") and owner_mage and direct.armor_time <= 0.0:
			# 3.5 times the distance is what it takes to land there; stop just short of your own nose.
			var back := (owner_mage.global_position - direct.global_position) * Vector3(1, 0, 1)
			_push.rpc(direct.peer_id, back.normalized() * clampf((back.length() - 2.0) * 3.5, 0.0, data.pull) + Vector3.UP * 3.0)
	# A near miss hurts less the further off it lands, and walls stop the blast.
	var blast := where - projectile.velocity.normalized() * 0.1
	for foe in foes_of(projectile.caster):
		var near: float = 1.0 - maxf(0.0, foe.distance_to_segment(where, where)) / data.splash
		if foe != direct and near > 0.0 and _open_between(blast, foe.chest_position()):
			hurt[foe] = data.damage * power * SPLASH_SHARE * near
	keeper.smash(where, data.splash * 0.6)
	_remove_projectile.rpc(projectile.id)
	_show_burst.rpc(where, spell, data.get("burst", data.splash * 0.6))
	for target: Player in hurt:
		var before := target.health
		_server_damage(target, hurt[target], Spells.is_critical(projectile.accuracy))
		if data.has("leech") and owner_mage and target.health < before:
			owner_mage.health = minf(100.0, owner_mage.health + (before - target.health) * data.leech)
			_show_burst.rpc(owner_mage.chest_position(), "heal", 0.6)


func _open_between(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _server_damage(target: Player, amount: float, critical := false) -> void:
	if not round_active:
		return
	target.cloak_time = 0.0
	if target.armor_time > 0.0:
		amount *= 0.5
	var absorbed := minf(target.shield, amount)
	target.shield -= absorbed
	target.health = maxf(0.0, target.health - (amount - absorbed))
	_show_damage.rpc(target.peer_id, amount - absorbed, critical)
	if target.health > 0.0:
		return
	if training:
		target.health = 100.0
		_show_burst.rpc(target.chest_position(), "heal", 1.0)
		if in_lair and not target.is_local:
			keeper.spill(target.chest_position() + Vector3.UP, DUMMY_COINS)
		elif not target.is_local:
			earn(DUMMY_COINS)
		return
	var winner := opponent_of(target.peer_id).peer_id
	scores[winner] += 1
	var final: bool = scores[winner] >= WINS_NEEDED
	_end_round.rpc(winner, scores, final)
	if not final:
		var session := _session
		await get_tree().create_timer(3.0).timeout
		if session == _session:
			_server_new_round()


# --- Things every machine shows ---

@rpc("any_peer", "call_local", "reliable")
func announce_loaded(spell: String, critical: bool) -> void:
	var p: Player = players.get(_sender())
	if p and (spell == "" or Spells.DATA.has(spell)):
		p.show_loaded(spell, critical)
		if spell != "":
			sounds.play_at("ready", p.chest_position(), -6.0)


@rpc("authority", "call_local", "reliable")
func _deflect_projectile(id: int, new_caster: int, where: Vector3, velocity: Vector3) -> void:
	if is_instance_valid(_projectiles.get(id)):
		_projectiles[id].deflect(new_caster, where, velocity)
		sounds.play_at("deflect", where)


@rpc("authority", "call_local", "reliable")
func _push(id: int, force: Vector3) -> void:
	var p: Player = players.get(id)
	if p and p.is_multiplayer_authority():
		p.push(force)


@rpc("authority", "call_local", "reliable")
func _trade_places(a: int, a_to: Vector3, b: int, b_to: Vector3) -> void:
	for move: Array in [[a, a_to], [b, b_to]]:
		var p: Player = players.get(move[0])
		Effects.burst(effects, move[1] + Vector3.UP, Spells.DATA.swap.color, 1.0)
		sounds.play_at("swap", move[1] + Vector3.UP)
		if p:
			p.jump_to(move[1])
			p.home = move[1]  # or a dummy would walk back into you


@rpc("authority", "call_local", "reliable")
func _show_landing(where: Vector3) -> void:
	Effects.shockwave(effects, where, Spells.DATA.leap.color, Spells.DATA.leap.splash)
	sounds.play_at("hit_boulder", where, -4.0)


@rpc("authority", "call_local", "reliable")
func _show_slap(id: int, target: int) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	p.model.slap()
	var hit: Player = players.get(target)
	if hit == null:
		sounds.play_at("throw", p.chest_position(), -6.0)
		return
	hit.model.get_slapped()
	Effects.burst(effects, hit.global_position + Vector3.UP * 1.35 * hit.body_size(), Color(1.0, 0.85, 0.6), 0.45)
	sounds.play_at("slap", hit.chest_position())


@rpc("authority", "call_local", "reliable")
func _show_quake(where: Vector3) -> void:
	Effects.shockwave(effects, where, Spells.DATA.quake.color, Spells.DATA.quake.radius)
	sounds.play_at("quake", where)


@rpc("authority", "call_local", "reliable")
func _wand_taken(id: int, stand: int, taken: String, left: String, into: int) -> void:
	stands[stand].hold(left)
	var p: Player = players.get(id)
	if p:
		p.take_wand(taken, into)
		sounds.play_at("pickup", p.chest_position())
		Effects.burst(effects, stands[stand].global_position + Vector3.UP, Wands.DATA[taken].color, 0.7)


@rpc("authority", "call_local", "reliable")
func _switch_slot(id: int, slot: int) -> void:
	var p: Player = players.get(id)
	if p and p.slot != slot:
		p.switch_to(slot)
		sounds.play_at("pickup", p.chest_position(), -12.0)


@rpc("authority", "call_local", "reliable")
func _spawn_zone(id: int, caster: int, spell: String, where: Vector3, yaw: float, power: float) -> void:
	var z := Zone.new()
	z.game = self
	z.id = id
	z.caster = caster
	z.spell = spell
	z.power = power
	z.position = where
	z.rotation.y = yaw
	_zones[id] = z
	effects.add_child(z)
	sounds.play_at(spell, where + Vector3.UP)


@rpc("authority", "call_local", "reliable")
func _remove_zone(id: int) -> void:
	var z: Zone = _zones.get(id)
	_zones.erase(id)
	if is_instance_valid(z):
		if z.spell == "ice_wall":
			Effects.burst(effects, z.global_position + Vector3.UP * 1.2, Spells.DATA.ice_wall.color, 1.6)
			sounds.play_at("hit_ice", z.global_position + Vector3.UP)
		z.queue_free()


@rpc("authority", "call_local", "reliable")
func _spawn_projectile(id: int, caster: int, spell: String, from: Vector3, velocity: Vector3, accuracy: float) -> void:
	var p := Projectile.new()
	p.game = self
	p.id = id
	p.caster = caster
	p.spell = spell
	p.velocity = velocity
	p.accuracy = accuracy
	p.position = from
	_projectiles[id] = p
	effects.add_child(p)
	sounds.play_at(Items.shot(spell).get("sound", "cast_" + spell), from)


@rpc("authority", "call_local", "reliable")
func _remove_projectile(id: int) -> void:
	if is_instance_valid(_projectiles.get(id)):
		_projectiles[id].queue_free()
	_projectiles.erase(id)


@rpc("authority", "call_local", "reliable")
func _show_burst(where: Vector3, spell: String, radius: float) -> void:
	var data := Items.shot(spell)
	Effects.burst(effects, where, data.color, radius)
	# Fire and ice bursts are impacts; shield and heal bursts are the spell itself.
	sounds.play_at(data.get("hit_sound", "hit_" + spell) if data.has("speed") else spell, where)


@rpc("authority", "call_local", "reliable")
func _show_bolt(from: Vector3, to: Vector3) -> void:
	Effects.bolt(effects, from, to, Spells.DATA.lightning.color)
	Effects.burst(effects, to, Spells.DATA.lightning.color, 0.6)
	sounds.play_at("lightning", from)


@rpc("authority", "call_local", "reliable")
func _do_blink(id: int, target: Vector3) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	Effects.burst(effects, p.chest_position(), Spells.DATA.blink.color, 0.9)
	sounds.play_at("blink", p.chest_position())
	if p.is_multiplayer_authority():
		p.blink_to(target)
	Effects.burst(effects, target + Vector3.UP, Spells.DATA.blink.color, 0.9)


@rpc("authority", "call_local", "reliable")
func _show_damage(id: int, amount: float, critical: bool) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	if amount < 0.5:
		Effects.burst(effects, p.chest_position(), Color(0.5, 0.75, 1.0), 0.5)
	if critical and amount >= 0.5:
		Effects.burst(effects, p.chest_position(), Color(1.0, 0.45, 0.15), 1.1)
		sounds.play_at("critical_hit", p.chest_position())
	sounds.play_at("hurt" if amount >= 0.5 else "blocked", p.chest_position())
	if p.is_local and amount > 0.0:
		hud.hurt()
