class_name Game
extends Node3D
## Connection, rounds and rules. You start in the lair (see enter_lair). The host is the server: it decides mana, hits and score.

const BOT_ID := 2
const MOST_MAGES := 4
const ANSWER := 6.0  # how long a friend may take to say which version they have
const PATIENCE := 20.0  # seconds, for a friend on Steam to answer
const WINS_NEEDED := 2
const MANA_REGEN := 12.0
const ITEM_RETURN := 10.0  # mana it takes a rune shield to send back a shot from an item
const CAST_COOLDOWN := 0.3
const CLASH_REACH := 0.6  # how wide shots may pass and still clash, on top of their own sizes: hands are never quite in line
const CLASH_EVEN := 0.08  # drawings closer than this are as good as each other
const SPLASH_SHARE := 0.5  # what a landing right beside a mage does, compared with a hit
## A click with no spell ready. "every" is the seconds in between.
const SLAP := {"damage": 6.0, "reach": 2.1, "knock": 7.0, "every": 0.6}
const GUST_EVERY := 0.6  # seconds between two shoves of a whirlwind
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ARENAS: Array[Dictionary] = [
	{"name": "Moon Ring", "scene": preload("res://scenes/arena.tscn")},
	{"name": "Witchwood", "scene": preload("res://scenes/witchwood.tscn")},
	{"name": "High Moon", "scene": preload("res://scenes/high_moon.tscn")},
	{"name": "Rimehold", "scene": preload("res://scenes/rimehold.tscn")},
	{"name": "Hexenkiez", "scene": preload("res://scenes/hexenkiez.tscn")},
	{"name": "Spellosseum", "scene": preload("res://scenes/spellosseum.tscn")},
	{"name": "Wizard's Lair", "scene": preload("res://scenes/lair.tscn")},
	{"name": "Night Garden", "scene": preload("res://scenes/night_garden.tscn")},
	{"name": "Monkey Road", "scene": preload("res://scenes/monkey_road.tscn")},
]
const LAIR := 6  # home. You duel in the arenas before it
const NIGHT := 7  # and guard the cauldron together in this one; see night_shift.gd
const CLIMB := 8  # or climb out of the mist together; see climb.gd
## Coins. Online duels pay double.
const ROUND_COINS := 15
const WIN_COINS := 40
const LOSS_COINS := 10
const DUMMY_COINS := 3

## Three of these are put out each round. Remove a name to leave that wand out of the game.
var wand_pool: Array = ["fire", "ice", "zap", "earth", "wind", "shadow", "plant"]
var port := 7777
var players := {}  # peer id -> Player
var scores := {}  # peer id -> rounds won
var round_active := false
var match_over := false

var stands: Array[WandStand] = []
var arena_choice := 0  # where the duel portal leads; the same for everyone in the lair
var in_lair := false
## While friends are over: peer id -> their "outfit", "loadout" and "look", the host first. Empty when you are alone.
var company := {}
var steam := SteamDoor.new()
var by_address := false  # friends find you by address instead of through Steam
var addresses := PackedStringArray()  # your own, for a friend to write down
var training := false  # all seven wands on stands, dummies, and nobody dies
var profile := Profile.new()

var _arena_shown := LAIR
var _settled := {}  # guests who have built the same place
var _same := {}  # who is at the door -> whether they have the same version of the game
var _at_door: Array[int] = []  # server only: friends who came during a duel, waiting till you are home
var _expected := {}  # server only: friends on their way in while we are out there -> since when
var _stepped_in := {}  # server only: who stands in which portal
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
@onready var footprints: Footprints = Footprints.new()
@onready var hunt: Hunt = Hunt.new()
@onready var night: NightShift = NightShift.new()
@onready var climb: Climb = Climb.new()
@onready var talk: AirTalk = AirTalk.new()
## Whichever of those two you are in: there you are all on one side.
var crew: NightShift:
	get: return climb if _arena_shown == CLIMB else night
@onready var effects: Node3D = $Effects
@onready var sounds: Sounds = $Sounds


func _ready() -> void:
	_setup_input()
	keeper.game = self
	add_child(keeper)
	items.game = self
	items.name = "Items"  # the same on every machine, or they could not call each other
	add_child(items)
	Thrift.apply(arena)
	footprints.game = self
	footprints.name = "Footprints"
	add_child(footprints)
	hunt.game = self
	hunt.name = "Hunt"
	add_child(hunt)
	night.game = self
	night.name = "Night"
	add_child(night)
	climb.game = self
	climb.name = "Climb"
	add_child(climb)
	talk.game = self
	talk.name = "Talk"
	add_child(talk)
	hud.leave_pressed.connect(leave.bind(""))
	steam.game = self
	steam.name = "Steam"
	add_child(steam)
	steam.called.connect(func(friend: String) -> void:
		if not together() and not multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
			sounds.play("portal", -14.0)
			hud.show_letter("%s lit a fire for you." % friend))
	multiplayer.connected_to_server.connect(func() -> void: _arrive.rpc_id(1, profile.loadout, profile.outfit))
	multiplayer.peer_connected.connect(_friend_in)
	# Deferred: replacing the connection while the engine is still handling its signal crashes it.
	multiplayer.peer_disconnected.connect(_guest_gone, CONNECT_DEFERRED)
	# A friend is only let in once you are home. Until then they hear nothing, so a duel cannot confuse them.
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _compare
	api.auth_timeout = 0.0
	api.peer_authenticating.connect(_knock)
	api.peer_authentication_failed.connect(_gave_up, CONNECT_DEFERRED)
	multiplayer.connection_failed.connect(func() -> void: part("Could not connect."), CONNECT_DEFERRED)
	multiplayer.server_disconnected.connect(func() -> void: part("Your friend is gone."), CONNECT_DEFERRED)
	enter_lair()
	hud.set_off()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--arena="):
			choose_arena(clampi(int(arg.trim_prefix("--arena=")), 0, LAIR - 1))
		elif arg == "--test-wands":
			test_wands()
		elif arg.begins_with("--try-items="):
			try_items(arg.trim_prefix("--try-items=").split(","))
		elif arg.begins_with("--hunt-after="):
			hunt.after = maxf(1.0, float(arg.trim_prefix("--hunt-after=")))
		elif arg.begins_with("--bosses"):
			night.only_bosses(arg.trim_prefix("--bosses").trim_prefix("="))
			_server_start_night()
		elif arg.begins_with("--night"):
			night.first = clampi(int(arg.trim_prefix("--night").trim_prefix("=")), 1, NightShift.WAVES)
			_server_start_night()
		elif arg.begins_with("--climb"):
			climb.begin_at(arg.trim_prefix("--climb").trim_prefix("="))
			_server_start_night(CLIMB)
		elif arg == "--first-time":  # as somebody who just got the game; your own things stay as they are
			profile = Profile.new("", false)
			enter_lair()
		elif arg.begins_with("--visit="):
			keeper.drop_at(arg.trim_prefix("--visit="))
		elif arg == "--host":
			host()
		elif arg == "--practice":
			practice()
		elif arg.begins_with("--join="):
			join(arg.trim_prefix("--join="))


## Physical keys, so WASD sits in the same place on AZERTY (ZQSD) and other layouts.
func _setup_input() -> void:
	var keys := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "jump": KEY_SPACE, "rematch": KEY_R, "swap": KEY_E, "dummy": KEY_F, "talk": KEY_T, "switch": KEY_Q, "slot1": KEY_1, "slot2": KEY_2, "home": KEY_B}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action, event)


func set_mouse_captured(captured: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	get_tree().paused = not captured and not together()  # with friends the world goes on
	hud.set_paused(not captured)


# --- The lair ---

## Home: where the game starts and where every duel ends. A friend who is over comes along.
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
	var ids: Array = company.keys() if together() else [1]
	for i in ids.size():
		_add_mage(ids[i], ids[i] == multiplayer.get_unique_id(), false, _look(ids[i]), company[ids[i]].outfit if together() else profile.outfit)
		_place_at_home(ids[i], arena.spawns[0] + Vector3(1.3 * ((i + 1) / 2) * (1 if i % 2 else -1), 0, 0), 0.0)
	var posts: Array[Vector3] = (arena as Lair).dummies
	for i in posts.size():
		_add_mage(BOT_ID + i, false, true, 2)
		_make_dummy(players[BOT_ID + i], posts[i])
	hud.show_game()
	set_mouse_captured(true)
	keeper.open()
	hud.show_letter(message)
	for id in _at_door:
		(multiplayer as SceneMultiplayer).complete_auth(id)
	_at_door.clear()


func _place_at_home(id: int, where: Vector3, yaw: float) -> void:
	players[id].reset_to(where, yaw)
	players[id].equip(company[id].loadout if together() else profile.loadout)


## What each portal does when you are alone; see PORTALS in lair.gd.
func enter_portal(to: String) -> void:
	sounds.play("portal", -5.0)
	if to == "training":
		test_wands()
	else:
		practice()


func _add_mage(id: int, local: bool, bot: bool, look: int, outfit := {}) -> void:
	var mage: Player = PLAYER_SCENE.instantiate()
	mage.setup(self, id, local, bot, look, outfit)
	players[id] = mage
	$Players.add_child(mage)


## Everyone who came to duel, so not the dummies you practise on.
func _fighters() -> Array:
	return players.values().filter(func(p: Player) -> bool: return not (training and p.is_bot))


func _make_dummy(mage: Player, post: Vector3) -> void:
	mage.passive = true
	mage.post = post
	mage.home = post
	mage.reset_to(post, PI)


# --- Connecting ---

func is_hosting() -> bool:
	return _online() and multiplayer.is_server()


func _online() -> bool:
	return not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func through_steam() -> bool:
	return steam.on and not by_address


## Your fire burns for friends on Steam, and there is a place left.
func has_room() -> bool:
	return is_hosting() and not multiplayer.multiplayer_peer is ENetMultiplayerPeer and company.size() < MOST_MAGES


## Opens the door for a friend. You stay in the lair until they arrive.
func host() -> void:
	if through_steam():
		var door := steam.open()
		if door:
			multiplayer.multiplayer_peer = door
			set_mouse_captured(true)
		else:
			hud.show_letter("Steam does not answer.")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MOST_MAGES - 1) != OK:
		hud.show_letter("Another game on this computer is already waiting.")
		return
	multiplayer.multiplayer_peer = peer
	addresses.clear()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			addresses.append(a)
	set_mouse_captured(true)


## Putting out the fire also sends your guests home.
func stop_hosting() -> void:
	if is_hosting():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_at_door.clear()
		for id: int in company.keys():
			if id != 1:
				_goodbye(id)


## The stone by the bowl has two sides: friends on Steam, and addresses. A fire that burns goes along with it.
func turn_stone() -> void:
	if not steam.on or together():
		return
	var lit := is_hosting()
	stop_hosting()
	by_address = not by_address
	if lit:
		host()


## Somebody is over, or you are at theirs.
func together() -> bool:
	return company.size() > 1


func visiting() -> bool:
	return together() and not multiplayer.is_server()


## Who to send movement and health to: not to friends whose lair is still being built.
func listeners() -> Array:
	var out := []
	for id: int in company:
		if id != multiplayer.get_unique_id() and (id == 1 or _settled.has(id)):
			out.append(id)
	return out


func join(address: String) -> void:
	stop_hosting()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), port) != OK:
		hud.show_letter("There is nobody at that address.")
		return
	_travel(peer)


## Goes to a friend on Steam whose fire burns.
func visit(friend: int) -> void:
	if together() or not steam.on:
		return
	stop_hosting()
	var peer := steam.reach(friend)
	if peer == null:
		hud.show_letter("Steam does not answer.")
		return
	_travel(peer)
	# Steam itself never gives up on a friend who does not answer.
	await get_tree().create_timer(PATIENCE).timeout
	if multiplayer.multiplayer_peer == peer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
		part("Your friend did not answer.")


func _travel(peer: MultiplayerPeer) -> void:
	_same.clear()
	_session += 1
	_clear_world()
	in_lair = false
	round_active = false
	$MenuCamera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	multiplayer.multiplayer_peer = peer
	hud.show_waiting()


## First both say which version of the game they have; see _compare.
func _knock(id: int) -> void:
	var api := multiplayer as SceneMultiplayer
	if multiplayer.is_server() and not multiplayer.multiplayer_peer is ENetMultiplayerPeer:  # that one counts for itself
		var others := api.get_authenticating_peers()
		others.erase(id)
		if api.get_peers().size() + others.size() >= MOST_MAGES - 1 or not steam.knows(multiplayer.multiplayer_peer, id):
			api.disconnect_peer.call_deferred(id)
			return
	api.send_auth(id, Edition.mine().to_utf8_buffer())
	var peer := multiplayer.multiplayer_peer
	await get_tree().create_timer(ANSWER).timeout  # versions from before this check never say anything
	if multiplayer.multiplayer_peer == peer and id in api.get_authenticating_peers() and not _same.has(id):
		_differ(id, "")


## Both ends have to open the door. The host waits while a duel with friends is going on.
func _compare(id: int, data: PackedByteArray) -> void:
	var api := multiplayer as SceneMultiplayer
	if _same.has(id) or not id in api.get_authenticating_peers():
		return
	var theirs := data.get_string_from_utf8()
	if not Edition.same(theirs):
		_differ.call_deferred(id, theirs)
		return
	_same[id] = true
	if multiplayer.is_server():
		get_tree().paused = false
	if multiplayer.is_server() and not in_lair and (together() or crew.on):
		_at_door.append(id)  # see _open_door
		if not crew.welcomes():
			hud.show_letter("Another friend waits at your door." if together() else "A friend waits at your door.")
	else:
		api.complete_auth(id)


func _differ(id: int, theirs: String) -> void:
	_same[id] = false  # said once is enough
	if id == 1:
		part(Edition.news(theirs))
		return
	hud.show_letter(Edition.news(theirs))
	var peer := multiplayer.multiplayer_peer
	await get_tree().create_timer(2.0).timeout  # they hear it themselves and leave; older ones do not
	if multiplayer.multiplayer_peer == peer and id in (multiplayer as SceneMultiplayer).get_authenticating_peers():
		(multiplayer as SceneMultiplayer).disconnect_peer(id)


func _gave_up(id: int) -> void:
	_at_door.erase(id)
	_same.erase(id)
	if id == 1:  # the host left before opening the door
		part("Your friend is gone.")


# --- Stepping into a night or a climb that is going on ---

## Server only. A duel is no place to walk into, and neither is a boss fight.
func _open_door() -> void:
	if _at_door.is_empty() or not crew.welcomes():
		return
	for id in _at_door:
		_expected[id] = Time.get_ticks_msec()
		(multiplayer as SceneMultiplayer).complete_auth(id)
	_at_door.clear()


## Somebody is on the doorstep, so no boss may appear just now. It takes them a moment, or they are not coming.
func expects_somebody() -> bool:
	return _expected.values().any(func(since: int) -> bool: return Time.get_ticks_msec() - since < 4000)


## The very first thing they hear is what it looks like here, so everything that happens after that makes sense to them.
func _friend_in(id: int) -> void:
	if not multiplayer.is_server() or in_lair or not crew.on:
		return
	if company.is_empty():
		company = {1: _myself()}
	var mages := {}
	for p: Player in crew.mages():
		mages[p.peer_id] = {"where": p.global_position, "yaw": p.rotation.y, "slots": p.slots, "slot": p.slot, "item": p.item, "left": p.item_left,
			"tome": [p.tome_open, p.tome_read, p.tome_rune], "health": p.health, "down": p.down, "rune": crew.souls.get(p.peer_id, "")}
	var plants := _zones.values().filter(func(z: Variant) -> bool: return is_instance_valid(z)).map(func(z: Zone) -> Array:
		return [z.id, z.caster, z.spell, z.global_position, z.rotation.y, z.power])
	_let_in.rpc_id(id, _arena_shown, company, _settled, {"active": round_active, "over": match_over, "world": arena_choice, "mages": mages, "zones": plants, "crew": crew.picture(),
		"stands": stands.map(func(s: WandStand) -> String: return s.wand),
		"items": items.spots.map(func(s: ItemSpot) -> Array: return [s.item, s.left])}, Garden.state())


func _myself() -> Dictionary:
	return {"outfit": profile.outfit.duplicate(), "loadout": profile.loadout.duplicate(), "look": 0}


@rpc("authority", "call_remote", "reliable")
func _let_in(where: int, everyone: Dictionary, settled: Dictionary, seen: Dictionary, garden: Dictionary) -> void:
	Garden.adopt(garden)
	arena_choice = seen.world
	company = everyone
	_settled = settled
	var dressed := {}
	for id: int in seen.mages:
		dressed[id] = company[id].outfit
	_start_match(seen.mages.keys(), false, where, false, dressed)
	round_active = seen.active
	match_over = seen.over
	crew.clear()
	crew.adopt(seen.crew)
	for i in mini(stands.size(), seen.stands.size()):
		stands[i].hold(seen.stands[i])
	for i in seen.items.size():
		items._put_out(i, seen.items[i][0], seen.items[i][1])
	for z: Array in seen.zones:
		_spawn_zone(z[0], z[1], z[2], z[3], z[4], z[5])
	for id: int in seen.mages:
		var p: Player = players[id]
		var one: Dictionary = seen.mages[id]
		p.reset_to(one.where, one.yaw)
		p.equip(one.slots, one.slot)
		p.hold_item(one.item, one.left)
		p.read_tome(one.tome[0], one.tome[1], one.tome[2])
		p.health = one.health
		if one.down:
			p.fall()
			if one.rune != "":
				crew._haunt(id, one.rune)


## And here they are, for everyone to see, themselves included.
@rpc("authority", "call_local", "reliable")
func _steps_in(id: int, who: Dictionary, where: Vector3) -> void:
	if not crew.on:
		return
	company[id] = who
	_settled[id] = true
	scores[id] = 0
	_add_mage(id, id == multiplayer.get_unique_id(), false, who.look, who.outfit)
	players[id].reset_to(where, arena.looks_from(where))
	players[id].equip(who.loadout)
	Effects.burst(effects, where + Vector3.UP, Lair.ALTAR_COLOR, 1.6)
	Effects.shockwave(effects, where, Lair.ALTAR_COLOR, 2.4)
	sounds.play_at("portal", where + Vector3.UP)
	if id == multiplayer.get_unique_id():
		set_mouse_captured(true)
	else:
		hud.show_letter("A friend is here!")


## The guest says which wands and clothes they brought, and appears on the altar in your lair.
@rpc("any_peer", "call_remote", "reliable")
func _arrive(wands: Array, outfit: Dictionary) -> void:
	var guest := multiplayer.get_remote_sender_id()
	if not is_hosting() or company.has(guest):
		return
	_stepped_in.clear()
	if not together():
		company = {1: _myself()}
	var worn := company.values().map(func(who: Dictionary) -> int: return who.look)
	var look: int = MageModel.PLAYER_LOOKS.filter(func(l: int) -> bool: return not l in worn)[0]
	var who := {"outfit": Outfits.clean(outfit), "loadout": Profile.clean_loadout(wands), "look": look}
	company[guest] = who
	if crew.on:
		_expected.erase(guest)
		_loadouts[guest] = who.loadout
		_steps_in.rpc(guest, who, crew.threshold(company.size() - 1))
		players[guest].shield = 20.0  # they may still be on their way when the first imp gets there
		players[guest].shield_time = 4.0
		return
	if in_lair:
		_add_mage(guest, false, false, look, who.outfit)
	else:
		enter_lair()  # you were passing the time with the bot
	_greet(guest)
	for id: int in company:
		if id == guest:
			_welcome.rpc_id(id, company, _settled, arena_choice, Garden.state())
		elif id != 1:
			_joined.rpc_id(id, guest, who)
	keeper.start_over()
	hud.show_letter("A friend is here!")


@rpc("authority", "call_remote", "reliable")
func _welcome(everyone: Dictionary, settled: Dictionary, world: int, garden: Dictionary) -> void:
	Garden.adopt(garden)
	arena_choice = world
	company = everyone
	_settled = settled
	enter_lair()
	_greet(multiplayer.get_unique_id())
	_settled_in.rpc_id(1)


## Another guest arrives while you are visiting.
@rpc("authority", "call_remote", "reliable")
func _joined(guest: int, who: Dictionary) -> void:
	if not together() or not in_lair:
		return
	company[guest] = who
	_add_mage(guest, false, false, who.look, who.outfit)
	_greet(guest)
	keeper.start_over()
	hud.show_letter("A friend is here!")


@rpc("any_peer", "call_remote", "reliable")
func _settled_in() -> void:
	var guest := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not company.has(guest):
		return
	_settled[guest] = true
	# Through the host, as two guests who arrive together may not know of each other yet.
	for id: int in company:
		if id != 1 and id != guest:
			_has_settled.rpc_id(id, guest)


@rpc("authority", "call_remote", "reliable")
func _has_settled(guest: int) -> void:
	_settled[guest] = true


## Which of the colours in mage_model.gd a mage wears.
func _look(id: int) -> int:
	return company[id].look if company.has(id) else 0


func _greet(guest: int) -> void:
	_place_at_home(guest, Lair.DOORSTEP, -PI * 0.35)  # with room for the camera behind them
	Effects.burst(effects, Lair.DOORSTEP + Vector3.UP, Lair.ALTAR_COLOR, 1.6)
	Effects.shockwave(effects, Lair.DOORSTEP, Lair.ALTAR_COLOR, 2.4)
	sounds.play_at("portal", Lair.DOORSTEP + Vector3.UP)


## A friend's connection is gone. Your fire keeps burning, so they can come back.
func _guest_gone(id: int) -> void:
	_same.erase(id)
	_expected.erase(id)
	if id != 1 and company.has(id) and is_hosting():  # 1 is the host; a guest hears about that separately
		_goodbye.rpc(id)


## The others stay together, also in the middle of a duel.
@rpc("authority", "call_local", "reliable")
func _goodbye(id: int) -> void:
	company.erase(id)
	_settled.erase(id)
	_stepped_in.clear()
	scores.erase(id)
	crew.forget_soul(id)
	keeper.start_over()
	var guest: Player = players.get(id)
	if guest:
		players.erase(id)
		guest.name = "leaving"
		guest.queue_free()
	if company.size() > 1:
		hud.show_letter("A friend went home.")
		if multiplayer.is_server() and round_active and not training:
			_check_round()
		return
	company = {}
	if in_lair:
		hud.show_letter("Your friend went home.")
	elif crew.on and multiplayer.is_server():  # you carry on alone, and they can come back
		hud.show_letter("Your friend went home.")
		if round_active:
			crew.server_count()
	else:
		enter_lair("Your friend went home.")


## Call when you change wands or clothes at home, so your friend sees it too.
func tell_friend(outfit: Dictionary) -> void:
	var me := local_player()
	if together() and me:
		company[me.peer_id] = {"outfit": outfit, "loadout": profile.loadout.duplicate(), "look": _look(me.peer_id)}
		_friend_changed.rpc(me.slots, me.slot, outfit, profile.loadout)


@rpc("any_peer", "call_remote", "reliable")
func _friend_changed(slots: Array, slot: int, outfit: Dictionary, loadout: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	var p: Player = players.get(id)
	if p == null or not company.has(id):
		return
	var dressed := Outfits.clean(outfit)
	company[id] = {"outfit": dressed, "loadout": Profile.clean_loadout(loadout), "look": _look(id)}
	if in_lair:
		p.equip(Profile.clean_loadout(slots), clampi(slot, 0, 1))
		if p.model.worn != dressed:
			p.model.dress(dressed)


# --- Travelling together ---

## You stand in this portal now, or in none (""). It takes you once you are all in it.
func step_into(to: String) -> void:
	_step.rpc_id(1, to)


@rpc("any_peer", "call_local", "reliable")
func _step(to: String) -> void:
	if not multiplayer.is_server() or not together() or not in_lair:
		return
	_stepped_in[_sender()] = to
	_portal_hums.rpc(_sender(), to)
	if not Lair.PORTALS.any(func(p: Dictionary) -> bool: return p.to == to):
		return
	for id: int in company:
		if _stepped_in.get(id, "") != to:
			return
	for id in multiplayer.get_peers():  # somebody is on the doorstep
		if not company.has(id):
			return
	_stepped_in.clear()
	_loadouts.clear()
	var dressed := {}
	var ids := company.keys()
	for id: int in ids:
		_loadouts[id] = company[id].loadout
		dressed[id] = company[id].outfit
	if to == "training":
		_start_match.rpc(ids + [BOT_ID], true, 1, true, dressed)
	else:
		_start_match.rpc(ids, false, arena_choice, false, dressed)
	_server_new_round()


## Someone rang the bell in the garden. Once all of you stand around it, the shift begins.
func _server_ring(place := LairGrounds.BELL, where := NIGHT) -> void:
	var ids: Array = company.keys() if together() else [1]
	for id: int in ids:
		if not players.has(id) or players[id].global_position.distance_to(place) > 6.0:
			return
	for id in multiplayer.get_peers():  # somebody is on the doorstep
		if not company.has(id):
			return
	var session := _session
	await get_tree().create_timer(1.6).timeout
	if session == _session and in_lair:
		night.parade.clear()
		climb.begin_at("")
		_server_start_night(where)


func _server_start_night(where := NIGHT) -> void:
	var ids: Array = company.keys() if together() else [1]
	_stepped_in.clear()
	_loadouts.clear()
	var dressed := {}
	for id: int in ids:
		_loadouts[id] = company[id].loadout if together() else profile.loadout.duplicate()
		dressed[id] = company[id].outfit if together() else profile.outfit
	_start_match.rpc(ids, false, where, false, dressed)
	_server_new_round()


@rpc("authority", "call_local", "reliable")
func _portal_hums(id: int, to: String) -> void:
	keeper.waiting[id] = to


@rpc("any_peer", "call_local", "reliable")
func _ask_home() -> void:
	if multiplayer.is_server() and not in_lair:
		_go_home.rpc()


@rpc("authority", "call_local", "reliable")
func _go_home() -> void:
	enter_lair()


## Against the bot, which brings a wand of its own if you do.
func practice(where := arena_choice) -> void:
	var brought := profile.loadout.any(func(w: String) -> bool: return w != "")
	_loadouts = {1: profile.loadout.duplicate(), BOT_ID: [wand_pool.pick_random() if brought else "", ""]}
	var dressed := {}
	for kind in Outfits.KINDS:
		if randf() < 0.5:
			dressed[kind] = Outfits.of_kind(kind).pick_random()
	dressed.animal = Animals.KINDS.pick_random()
	_start_match([1, BOT_ID], true, where, false, {1: profile.outfit, BOT_ID: dressed})
	_server_new_round()


## Witchwood without scores: all seven wands and one dummy.
func test_wands() -> void:
	_loadouts = {1: profile.loadout.duplicate()}
	_start_match([1, BOT_ID], true, 1, true, {1: profile.outfit})
	_server_new_round()


## Training with a dummy that stands still, and these items right in front of you.
func try_items(names: PackedStringArray) -> void:
	for item in names:
		if Items.DATA.has(item):
			items.trying.append(item)
	_loadouts = {1: profile.loadout.duplicate()}
	_start_match([1, BOT_ID], true, arena_choice, true, {1: profile.outfit})
	_server_new_round()


func choose_arena(index: int) -> void:
	arena_choice = index


## Picking, pulling, catching, wishing and petting; see garden.gd. The host decides, everyone sees it.
func ask_garden(what: String, which: int) -> void:
	_ask_garden.rpc_id(1, what, which)


@rpc("any_peer", "call_local", "reliable")
func _ask_garden(what: String, which: int) -> void:
	if multiplayer.is_server() and in_lair and keeper.garden.allows(what, which):
		_garden_event.rpc(what, which, _sender(), randi())
		if what == "ring":
			_server_ring()
		elif what == "climb":
			_server_ring(LairGrounds.TORII, CLIMB)


@rpc("authority", "call_local", "reliable")
func _garden_event(what: String, which: int, who: int, luck: int) -> void:
	if in_lair:
		keeper.garden.happen(what, which, who == multiplayer.get_unique_id(), luck)


## Whatever goes on at the tables, in the tower and by the sea; see lair_place.gd. The host decides, everyone sees it.
func ask_place(place: String, what: String, data: Variant = null) -> void:
	_ask_place.rpc_id(1, place, what, data)


@rpc("any_peer", "call_local", "reliable")
func _ask_place(place: String, what: String, data: Variant) -> void:
	if multiplayer.is_server() and in_lair and keeper.places.has(place):
		keeper.places[place].asked(_sender(), what, data)


func tell_place(place: String, what: String, data: Variant = null, only := 0) -> void:
	for id: int in [only] if only else [1] + listeners():
		if id == 1 or multiplayer.get_peers().has(id):
			_place_event.rpc_id(id, place, what, data)


@rpc("authority", "call_local", "reliable")
func _place_event(place: String, what: String, data: Variant) -> void:
	if in_lair and keeper.places.has(place):
		keeper.places[place].happen(what, data)


## Off a big mushroom. Everyone hears it.
func bounced(where: Vector3) -> void:
	_show_bounce.rpc(where)


@rpc("any_peer", "call_local", "unreliable")
func _show_bounce(where: Vector3) -> void:
	if in_lair:
		sounds.play_at("boing", where)
		Effects.dust(effects, where, Vector3.UP)


## Someone turned the stone beside the duel portal.
func point_portal(index: int) -> void:
	_ask_world.rpc_id(1, index)


@rpc("any_peer", "call_local", "reliable")
func _ask_world(index: int) -> void:
	if multiplayer.is_server() and in_lair and index >= 0 and index < LAIR:
		_set_world.rpc(index)


@rpc("authority", "call_local", "reliable")
func _set_world(index: int) -> void:
	choose_arena(index)
	if in_lair:
		var where: Vector3 = Lair.PORTALS[0].where
		Effects.burst(effects, where + Vector3(0, 1.8, 0.4), Lair.WORLDS[index], 1.3)
		sounds.play_at("portal", where + Vector3.UP, -6.0)


func _show_arena(index: int) -> void:
	if index == _arena_shown:
		return
	_arena_shown = index
	remove_child(arena)
	arena.queue_free()
	arena = ARENAS[index].scene.instantiate()
	add_child(arena)
	Thrift.apply(arena)
	sounds.play_music(arena.tune)
	hud.set_off()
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
	mesh.geometry_collision_mask = 1  # the edges stand where nobody walks
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 42.0
	mesh.filter_baking_aabb = AABB(Vector3(-arena.radius, arena.floor_y - 0.5, -arena.radius), Vector3(arena.radius * 2.0, 5.5 - arena.floor_y, arena.radius * 2.0))
	if arena.walkable.has_volume():
		mesh.filter_baking_aabb = arena.walkable
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var region := get_node_or_null("Nav") as NavigationRegion3D
	if region == null:
		region = NavigationRegion3D.new()
		region.name = "Nav"
		add_child(region)
	region.navigation_mesh = mesh


## Testing mode: the nearest dummy stands still, or fights back with a random wand.
func _toggle_dummy() -> void:
	_wake_dummy.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _wake_dummy() -> void:
	var me: Player = players.get(_sender())
	if not multiplayer.is_server() or not training or me == null:
		return
	var dummy: Player = null
	for foe in foes_of(me.peer_id):
		if foe.is_bot and (dummy == null or foe.global_position.distance_to(me.global_position) < dummy.global_position.distance_to(me.global_position)):
			dummy = foe
	if dummy:
		_set_dummy.rpc(dummy.peer_id, not dummy.passive, "" if not dummy.passive else wand_pool.pick_random())


@rpc("authority", "call_local", "reliable")
func _set_dummy(id: int, passive: bool, wand: String) -> void:
	var dummy: Player = players.get(id)
	if dummy:
		dummy.passive = passive
		dummy.equip(["", ""])
		dummy.take_wand(wand)


## Home from a duel. With friends you all go, and stay together.
func leave(message := "") -> void:
	if together():
		if not in_lair:
			_ask_home.rpc_id(1)
	elif is_hosting() or not _online():
		enter_lair(message)
	else:
		part(message)


## Ends a visit, or an attempt at one, and takes you to your own lair.
func part(message := "") -> void:
	# Losing the host raises two signals; the first one has already cleaned up.
	if message != "" and not _online():
		return
	if _online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	company = {}
	_settled.clear()
	_at_door.clear()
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
	footprints.clear()
	hunt.clear()
	night.clear()
	climb.clear()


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
	if (with_bot or arena.hunter != "") and multiplayer.is_server():
		_make_nav()
	scores.clear()
	for i in ids.size():
		var id: int = ids[i]
		_add_mage(id, id == multiplayer.get_unique_id(), with_bot and id == BOT_ID, (2 if id == BOT_ID else _look(id)) if together() else i, outfits.get(id, {}))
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
	var wild := id == 0 or me is Pest  # at night you are all on the same side
	for other: Player in players.values():
		if crew.on:
			if other.down or (other is Pest) == wild or (other is Pest and not (other as Pest).solid()):
				continue
		elif other == me or other.down or (me and me.is_bot and other.is_bot):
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
	crew.clear()  # or what is left of the last one would get a place too
	if climb.on:
		climb.server_lay()  # a new road every time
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
	# With more than two of you, everyone gets a corner, and not the same one each time.
	var seats := range(maxi(arena.corners.size(), players.size()))
	if _fighters().size() > 2:
		seats.shuffle()
	_prepare_round.rpc(scores, wands.slice(0, stands.size()), _loadouts, seats)
	items.server_stock()
	var session := _session
	await get_tree().create_timer(maxf(2.0, hud.on_the_way() + 1.2)).timeout
	if session == _session:
		_begin_round.rpc()


@rpc("authority", "call_local", "reliable")
func _prepare_round(new_scores: Dictionary, wands: Array, loadouts: Dictionary, seats: Array) -> void:
	scores = new_scores
	round_active = false
	match_over = false
	for child in effects.get_children():
		child.queue_free()
	_projectiles.clear()
	_zones.clear()
	footprints.clear()
	hunt.clear()
	night.clear()
	climb.clear()
	var i := 0
	for p: Player in players.values():
		var spot: Vector3 = arena.spawns[i] if _fighters().size() <= 2 and i < 2 else arena.corners[seats[i] % arena.corners.size()]
		if training and p.is_bot:
			spot = p.post
		p.reset_to(spot, arena.looks_from(spot))
		p.equip(loadouts.get(p.peer_id, []))
		i += 1
	for k in stands.size():
		stands[k].hold(wands[k] if k < wands.size() else "")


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
	hunt.over()
	scores = new_scores
	match_over = final
	for p: Player in players.values():
		p.cancel_stroke()
	var won := winner == multiplayer.get_unique_id()
	sounds.play("win" if won else "lose", -5.0)
	var pay := ROUND_COINS if won else 0
	if final:
		keeper.refill()
		pay += WIN_COINS if won else LOSS_COINS
		if won:
			profile.win(_arena_shown)
			if local_player() and local_player().slots.count("") == 2:
				did("bare")
	earn(pay * (2 if together() else 1))
	if won and local_player():
		if local_player().health >= 100.0:
			did("unhurt")
		elif local_player().health <= 20.0:
			did("close")
	var hero: Player = players.get(winner)
	if hero:
		Effects.burst(effects, hero.global_position + Vector3.UP * 2.6, Color(1.0, 0.75, 0.25), 1.6 if final else 0.9)
	if final:
		_open_gates()


## After the last round two portals open near you: one home, one for a rematch.
func _open_gates() -> void:
	var session := _session
	await get_tree().create_timer(1.3).timeout
	var me := local_player()
	if session != _session or not match_over or me == null:
		return
	for p: Player in players.values():
		p.get_up()  # or they could not walk through one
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

## Something happened that today's dare may be about; see dares.gd.
func did(what: String) -> void:
	if Dares.did(profile, what):
		sounds.play("hoot", -2.0)
		sounds.play("chime", -4.0)


func earn(coins: int) -> void:
	if coins > 0:
		profile.earn(coins)
		if local_player():
			Effects.glint(effects, local_player().chest_position())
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
	_open_door()
	_clash_shots()
	for p: Player in players.values():
		if round_active:
			p.mana = minf(100.0, p.mana + MANA_REGEN * delta * (4.0 if training else 1.5 if crew.on else 1.0))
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
		if p is Pest:  # see NightShift._tell_where
			continue
		for id: int in listeners():
			_sync_stats.rpc_id(id, p.peer_id, p.health, p.mana, p.shield, timers)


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
	if caster == null or not caster.can_act() or not spell in Wands.spells(caster.wand):
		return
	if not target.is_finite() or not is_finite(accuracy):
		return
	var data: Dictionary = Spells.DATA[spell]
	var now := Time.get_ticks_msec() / 1000.0
	if caster.mana < data.mana or now - _last_cast.get(id, -10.0) < CAST_COOLDOWN:
		return
	_last_cast[id] = now
	caster.mana -= data.mana
	caster.cloak_time = 0.0  # any spell gives you away
	accuracy = clampf(accuracy, 0.0, 1.0)
	var power := Spells.power(accuracy)
	var critical := Spells.is_critical(accuracy)
	var from := caster.hand_position()
	if data.has("creeps"):  # out of the ground in front of your feet
		from = Vector3(caster.global_position.x, caster.ground_below() + Projectile.ROOTS, caster.global_position.z)
		if ((target - from) * Vector3(1, 0, 1)).length() < 2.0:
			target = from - caster.basis.z
	if data.has("speed"):
		if from.is_equal_approx(target):
			target = from - caster.basis.z
		server_shoot(id, spell, from, target, accuracy)
		return
	if data.has("zone"):
		_next_zone += 1
		var place: Vector3 = caster.global_position - caster.basis.z * data.get("ahead", 0.0)
		place.y = caster.ground_below()
		if spell == "snapjaw":
			place = _planting_spot(caster, target, data.reach)
			for old: Zone in _zones.values():
				if old.spell == spell and old.caster == id and not old.seeded():
					server_remove_zone(old.id)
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
			server_kill_plants(from, to, 0.35, id, spell)
			keeper.smash(to, 0.8)
			if enemy:
				_server_damage(enemy, data.damage * power, critical, caster)
				crew.server_arc(enemy, data.damage * power * 0.7, caster)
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
		"briar":
			caster.briar_time = data.duration * power
			_show_burst.rpc(caster.chest_position(), spell, 1.0)
		"quake":
			_show_quake.rpc(caster.global_position)
			keeper.smash(caster.global_position, data.radius)
			server_kill_plants(caster.global_position, caster.global_position, data.radius, id, spell)
			for enemy in foes_of(id):
				# Jumping over the shockwave, standing well above or below it, or stone skin avoids it.
				if enemy.global_position.distance_to(caster.global_position) < data.radius \
						and absf(enemy.global_position.y - caster.global_position.y) < 2.0 and not enemy.is_airborne() and enemy.armor_time <= 0.0:
					enemy.slow_time = maxf(enemy.slow_time, data.slow * power)
					_push.rpc(enemy.peer_id, Vector3.UP * 5.5)
					_server_damage(enemy, data.damage * power, critical, caster, true)
		"swap":
			var enemy := foe_ahead(caster)
			if enemy:
				caster.root_time = 0.0
				enemy.root_time = 0.0
				_trade_places.rpc(id, enemy.global_position, enemy.peer_id, caster.global_position)
		"hotfoot":
			caster.hot_time = data.duration * power
			caster.hot_power = power
			_show_burst.rpc(caster.global_position, spell, 1.0)
		"leap":
			# Leaping again before you come down adds to the landing.
			var before: Dictionary = _leaps.get(id, {"power": 0.0, "critical": false})
			_leaps[id] = {"power": before.power + power, "critical": before.critical or critical, "aloft": caster.is_airborne(), "until": now + 8.0}
			_show_burst.rpc(caster.global_position, spell, 0.7)
			_push.rpc(id, Vector3.UP * data.lift)
		"blink":
			caster.root_time = 0.0  # out of the jaws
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
	if p == null or not p.can_act() or now < _next_slap.get(id, 0.0):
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
	if hunt.in_the_way(p.chest_position(), p.chest_position() + ahead * 1.4, 0.2, id):
		hunt.server_shove(ahead, 5.0)
		hunt._flinch.rpc()
	if target:
		if target.armor_time <= 0.0:
			_push.rpc(target.peer_id, ahead * SLAP.knock + Vector3.UP * 1.5)
		_server_damage(target, SLAP.damage, false, p)


func server_shoot(id: int, shot: String, from: Vector3, target: Vector3, accuracy: float) -> void:
	_next_projectile += 1
	_spawn_projectile.rpc(_next_projectile, id, shot, from, _launch(shot, from, target), accuracy)


## Starting velocity for a shot. Arcing ones are thrown high enough to come down on the target.
func _launch(spell: String, from: Vector3, target: Vector3) -> Vector3:
	var data := Items.shot(spell)
	if data.has("creeps"):
		target.y = from.y
	if not data.has("gravity"):
		return (target - from).normalized() * data.speed
	var flight := clampf(from.distance_to(target) / data.speed, 0.05, 2.0)
	var aim := from + (target - from).limit_length(data.speed * 2.0)
	return (aim - from) / flight + Vector3.UP * data.gravity * flight * 0.5


## Frog Leap: the ground shakes where you come down, harder for every leap since you left it.
func _watch_leap(id: int) -> void:
	var leap: Dictionary = _leaps[id]
	var p: Player = players[id]
	var was: float = leap.get("high", p.global_position.y)
	leap.high = p.global_position.y
	if leap.aloft and leap.high < was and _stomp(p, leap, was):
		return
	if p.is_airborne():
		leap.aloft = true
	elif leap.aloft:
		_leaps.erase(id)
		var data: Dictionary = Spells.DATA.leap
		var where := p.global_position
		_show_landing.rpc(where)
		keeper.smash(where, data.splash * 0.6)
		server_kill_plants(where, where, data.splash, id, "leap")
		for foe in foes_of(id):
			var near: float = 1.0 - maxf(0.0, foe.distance_to_segment(where, where)) / data.splash
			if near > 0.0 and _open_between(where + Vector3.UP * 0.5, foe.chest_position()):
				_server_damage(foe, data.damage * leap.power * near, leap.critical, p, true)
	if Time.get_ticks_msec() / 1000.0 > leap.until:
		_leaps.erase(id)


## Coming down on somebody's head, in the air or not. It throws you up again, so you can go on to the next one, but every
## bounce is weaker than the one before.
func _stomp(p: Player, leap: Dictionary, was: float) -> bool:
	var data: Dictionary = Spells.DATA.leap
	for foe in foes_of(p.peer_id):
		var under := foe.below(p.global_position)
		var top := foe.crown()
		var gap := under - p.global_position
		if was < top - 0.35 or p.global_position.y > top + 0.15 or Vector2(gap.x, gap.z).length() > foe.girth() + 0.45:
			continue
		var where := Vector3(under.x, top, under.z)
		_show_stomp.rpc(where)
		_push.rpc(p.peer_id, Vector3.UP * data.bounce)
		var power: float = leap.power
		leap.power *= 0.6
		leap.high = p.global_position.y
		leap.until = Time.get_ticks_msec() / 1000.0 + 8.0
		if leap.power < 0.2:
			_leaps.erase(p.peer_id)
		_server_damage(foe, data.stomp * power, leap.critical, p, true)
		return true
	return false


## Whirlwind: anyone who comes close is shoved off, unless they wear stone skin.
func _blow_away(caster: Player) -> void:
	var data: Dictionary = Spells.DATA.whirlwind
	var now := Time.get_ticks_msec() / 1000.0
	var reach: float = NightShift.BLAZE.reach if caster.blaze_time > 0.0 else data.reach
	hunt.server_gust(caster.global_position, reach, data.knock)
	for foe in foes_of(caster.peer_id):
		var gap := foe.global_position - caster.global_position
		if gap.length() > reach or foe.armor_time > 0.0 or now < _next_gust.get(foe.peer_id, 0.0):
			continue
		_next_gust[foe.peer_id] = now + GUST_EVERY
		gap.y = 0.0
		var away := gap.normalized() if gap.length() > 0.01 else -caster.basis.z
		_show_burst.rpc(foe.chest_position(), "whirlwind", 0.8)
		_push.rpc(foe.peer_id, away * data.knock + Vector3.UP * 3.0)
		if caster.blaze_time > 0.0:
			_server_damage(foe, NightShift.BLAZE.damage, false, caster, true)


## Rune Shield: the shot flies back at whoever cast it, for the mana it cost them. Too little left? Then the shield
## breaks, and this returns false.
func server_deflect(projectile: Projectile, by: Player) -> bool:
	var price: float = Items.shot(projectile.spell).get("mana", ITEM_RETURN)
	if by.mana < price:
		by.rune_time = 0.0
		_show_runes_break.rpc(by.chest_position())
		return false
	by.mana -= price
	var from := projectile.global_position
	var owner_mage: Player = players.get(projectile.caster)
	var back := owner_mage.chest_position() if owner_mage else hunt.hunter.chest() if hunt.hunter else from - projectile.velocity
	_deflect_projectile.rpc(projectile.id, by.peer_id, from, _launch(projectile.spell, from, back))
	return true


@rpc("authority", "call_local", "reliable")
func _show_runes_break(where: Vector3) -> void:
	Effects.burst(effects, where, Spells.DATA.rune_shield.color, 1.2)
	sounds.play_at("smash", where)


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
	if p == null or not p.can_act() or stand < 0 or stand >= stands.size() or stands[stand].wand == "" or stands[stand].wand in p.slots:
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


## Where you aim, or against whatever is in the way, and then down to the ground.
func _planting_spot(caster: Player, target: Vector3, reach: float) -> Vector3:
	var from := caster.chest_position()
	var to := from + (target - from).limit_length(reach)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if hit:
		to = hit.position + hit.normal * 0.4
	to = arena.confine(to)  # not off a cliff
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(to, to + Vector3.DOWN * 40.0, 1))
	return ground.position if ground else Vector3(to.x, caster.ground_below(), to.z)


func server_bite(zone: Zone, foe: Player) -> void:
	_show_bite.rpc(zone.id, foe.global_position)
	_server_damage(foe, Spells.DATA.snapjaw.damage * zone.power, zone.power > 1.25, players.get(zone.caster))


@rpc("authority", "call_local", "reliable")
func _show_bite(id: int, where: Vector3) -> void:
	if is_instance_valid(_zones.get(id)):
		_zones[id].bite(where)
		sounds.play_at("snap", where + Vector3.UP * 0.5)


func server_remove_zone(id: int) -> void:
	if _zones.has(id):
		_remove_zone.rpc(id)


func server_burn_projectiles(owner_id: int, centre: Vector3, radius: float) -> void:
	for p in _projectiles.values():
		if is_instance_valid(p) and p.caster != owner_id and not (crew.on and p.caster) and p.global_position.distance_to(centre) < radius:
			_show_burst.rpc(p.global_position, p.spell, 0.5)
			_remove_projectile.rpc(p.id)


## Shots from different mages that meet in the air: the better drawing flies on, and equals take each other out.
func _clash_shots() -> void:
	var flying := _projectiles.values().filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())
	for i in flying.size():
		for j in i:
			var a: Projectile = flying[i]
			var b: Projectile = flying[j]
			if a.caster == b.caster or (crew.on and a.caster and b.caster) or Items.shot(a.spell).has("creeps") or Items.shot(b.spell).has("creeps") or not _projectiles.has(a.id) or not _projectiles.has(b.id):
				continue
			# Both moved during the last step, so look for the moment in it when they were closest.
			var apart := a.before - b.before
			var change := a.global_position - b.global_position - apart
			var when := clampf(-apart.dot(change) / maxf(change.length_squared(), 0.0001), 0.0, 1.0)
			var reach: float = Items.shot(a.spell).get("size", 0.3) + Items.shot(b.spell).get("size", 0.3) + CLASH_REACH
			if (apart + change * when).length() > reach:
				continue
			var at_a := a.before.lerp(a.global_position, when)
			var at_b := b.before.lerp(b.global_position, when)
			if not _open_between(at_a, at_b):
				continue
			var better := a.strength() - b.strength()
			var losers: Array[Projectile] = [a, b]
			if absf(better) >= CLASH_EVEN:
				losers.erase(a if better > 0.0 else b)
			_show_clash.rpc((at_a + at_b) / 2.0, a.spell, b.spell, losers.size() == 2)
			for loser in losers:
				if loser.spell == "bomb":
					server_projectile_hit(loser, at_a if loser == a else at_b, null)
				else:
					_remove_projectile.rpc(loser.id)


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
		if data.has("pins") and direct.shield <= 0.0 and direct.armor_time <= 0.0:
			direct.root_time = maxf(direct.root_time, data.pins)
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
			if data.has("slow") and foe is Pest:
				foe.slow_time = data.slow
	if direct is Pest and (direct as Pest).kind == "pumpkin" and data.splash >= 2.5:  # that is a blast as well
		hurt[direct] *= SPLASH_SHARE
	server_kill_plants(blast, blast, data.splash, projectile.caster, spell)
	keeper.smash(where, data.splash * 0.6)
	_remove_projectile.rpc(projectile.id)
	_show_burst.rpc(where, spell, data.get("burst", data.splash * 0.6))
	for target: Player in hurt:
		var before := target.health
		_server_damage(target, hurt[target], Spells.is_critical(projectile.accuracy), owner_mage, target != direct or data.splash >= 2.5)
		if data.has("leech") and owner_mage and not owner_mage.down and target.health < before:
			owner_mage.health = minf(100.0, owner_mage.health + (before - target.health) * data.leech)
			_show_burst.rpc(owner_mage.chest_position(), "heal", 0.6)


## The Snapjaw nearest to the start of this line that is no friend of "by", or null.
func plant_in_the_way(from: Vector3, to: Vector3, reach: float, by: int) -> Zone:
	var best: Zone = null
	if crew.on:  # they are all yours
		return null
	for zone: Zone in _zones.values():
		if zone.spell == "snapjaw" and zone.caster != by and _to_plant(zone, from, to) < reach \
				and (best == null or from.distance_to(zone.global_position) < from.distance_to(best.global_position)):
			best = zone
	return best


func _to_plant(zone: Zone, from: Vector3, to: Vector3) -> float:
	var heart := zone.global_position + Vector3.UP * 0.25
	return maxf(0.0, Geometry3D.get_closest_point_to_segment(heart, from, to).distance_to(heart) - 0.45)


## Any attack kills the Snapjaws of others and frees whoever they hold. Your own only burn in a fireball, or you
## would free a mage by hitting them.
func server_kill_plants(from: Vector3, to: Vector3, reach: float, by: int, spell: String) -> void:
	hunt.server_struck(from, to, reach, by, spell)
	keeper.server_struck(from, to, reach, by, spell)
	if crew.on:
		return
	for zone: Zone in _zones.values():
		if zone.spell != "snapjaw" or (zone.caster == by and spell != "fireball"):
			continue
		var heart := zone.global_position + Vector3.UP * 0.4
		if _to_plant(zone, from, to) >= reach or not _open_between(Geometry3D.get_closest_point_to_segment(heart, from, to) + Vector3.UP * 0.1, heart):
			continue
		if zone.caster != by and is_instance_valid(zone.prey):
			zone.prey.root_time = 0.0
		server_remove_zone(zone.id)


func _open_between(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


## "by" is whoever did it, who may prick themselves on a Briar Coat. A blast is harm from the air or the ground
## around the target, which is all an armoured pumpkin minds.
func _server_damage(target: Player, amount: float, critical := false, by: Player = null, blast := false) -> void:
	if not round_active:
		return
	if target is Pest:
		crew.server_hurt(target, amount, critical, by, blast)
		return
	target.cloak_time = 0.0
	if target.armor_time > 0.0:
		amount *= 0.5
	var back: float = amount * Spells.DATA.briar.share if target.briar_time > 0.0 else 0.0
	amount -= back
	var absorbed := minf(target.shield, amount)
	target.shield -= absorbed
	if in_lair and keeper.server_washed(target, amount - absorbed):
		return
	target.health = maxf(0.0, target.health - (amount - absorbed))
	_show_damage.rpc(target.peer_id, amount - absorbed, critical)
	if by and by != target:
		hunt.server_note(by.peer_id, target.peer_id, amount)
	if target.health > 0.0:
		if back > 0.0 and by and by != target:
			_show_burst.rpc(by.chest_position(), "briar", 0.5)
			_server_damage(by, back)
		return
	if training:
		target.health = 100.0
		_show_burst.rpc(target.chest_position(), "heal", 1.0)
		if target.is_bot:
			_pay_for_dummy.rpc(target.chest_position() + Vector3.UP)
		return
	_fell.rpc(target.peer_id)
	_check_round(target.peer_id)


## The round ends when one mage is left standing.
func _check_round(last_down := 0) -> void:
	if crew.on:
		crew.server_count()
		return
	var standing := players.values().filter(func(p: Player) -> bool: return not p.down)
	if standing.size() > 1:
		hunt.server_death()
		return
	if standing.is_empty():
		standing = players.values().filter(func(p: Player) -> bool: return p.peer_id != last_down)
	var winner: int = standing[0].peer_id
	scores[winner] = scores.get(winner, 0) + 1
	var final: bool = scores[winner] >= WINS_NEEDED
	_end_round.rpc(winner, scores, final)
	if not final:
		var session := _session
		await get_tree().create_timer(3.0).timeout
		if session == _session:
			_server_new_round()


# --- Things every machine shows ---

## At home the coins fall on the floor. Everyone finds their own.
@rpc("authority", "call_local", "reliable")
func _pay_for_dummy(where: Vector3) -> void:
	if in_lair:
		keeper.spill(where, DUMMY_COINS)
	else:
		earn(DUMMY_COINS)


@rpc("authority", "call_local", "reliable")
func _fell(id: int) -> void:
	var p: Player = players.get(id)
	if p:
		p.fall()


@rpc("authority", "call_local", "reliable")
func _smash(where: Vector3, reach: float) -> void:
	keeper.break_pots(where, reach)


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
		SpellLooks.impact(effects, move[1] + Vector3.UP, "swap", 1.0)
		sounds.play_at("swap", move[1] + Vector3.UP)
		if p:
			p.jump_to(move[1])
			p.home = move[1]  # or a dummy would walk back into you


@rpc("authority", "call_local", "reliable")
func _show_landing(where: Vector3) -> void:
	Effects.shockwave(effects, where, Spells.DATA.leap.color, Spells.DATA.leap.splash)
	sounds.play_at("hit_boulder", where, -4.0)


@rpc("authority", "call_local", "reliable")
func _show_stomp(where: Vector3) -> void:
	Effects.shockwave(effects, where, Spells.DATA.leap.color, 1.4)
	SpellLooks.impact(effects, where, "leap", 0.8)
	sounds.play_at("stomp", where, 2.0)
	sounds.play_at("slap", where)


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
	if not hit is Pest:
		hit.model.get_slapped()
	if p.is_local:
		did("slap")
	Effects.burst(effects, hit.global_position + Vector3.UP * 1.35 * hit.body_size(), Color(1.0, 0.85, 0.6), 0.45)
	sounds.play_at("slap", hit.chest_position())


@rpc("authority", "call_local", "reliable")
func _show_quake(where: Vector3) -> void:
	Effects.shockwave(effects, where, Spells.DATA.quake.color, Spells.DATA.quake.radius)
	SpellLooks.erupt(effects, where, Spells.DATA.quake.radius * 0.35)
	SpellLooks.erupt(effects, where, Spells.DATA.quake.radius * 0.75)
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
			SpellLooks.impact(effects, z.global_position + Vector3.UP * 1.2, "ice_wall", 1.6)
			sounds.play_at("hit_ice", z.global_position + Vector3.UP)
		elif z.spell == "snapjaw":
			SpellLooks.impact(effects, z.global_position + Vector3.UP * 0.4, "snapjaw", 0.8)
			sounds.play_at("hit_bloodthorn", z.global_position)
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
	SpellLooks.impact(effects, where, spell, radius)
	# Fire and ice bursts are impacts; shield and heal bursts are the spell itself.
	sounds.play_at(data.get("hit_sound", "hit_" + spell) if data.has("speed") else spell, where)


@rpc("authority", "call_local", "reliable")
func _show_clash(where: Vector3, a: String, b: String, even: bool) -> void:
	for spell: String in [a, b]:
		Effects.burst(effects, where, Items.shot(spell).color * 0.8, 1.0 if even else 0.6)
	Effects.sparks(effects, where, Items.shot(a).color, Items.shot(b).color, 26 if even else 16)
	sounds.play_at("clash", where)


@rpc("authority", "call_local", "reliable")
func _show_bolt(from: Vector3, to: Vector3) -> void:
	Effects.bolt(effects, from, to, Spells.DATA.lightning.color)
	SpellLooks.twinkle(effects, to, Spells.DATA.lightning.color, 0.9)
	sounds.play_at("lightning", from)


@rpc("authority", "call_local", "reliable")
func _do_blink(id: int, target: Vector3) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	SpellLooks.impact(effects, p.chest_position(), "blink", 0.9)
	sounds.play_at("blink", p.chest_position())
	if p.is_multiplayer_authority():
		p.blink_to(target)
	SpellLooks.impact(effects, target + Vector3.UP, "blink", 0.9)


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
