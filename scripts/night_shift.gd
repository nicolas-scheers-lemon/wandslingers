class_name NightShift
extends Node
## Co-op, for one to four mages. You guard the cauldron in the night garden while waves of pests come out of the forest;
## the fifth brings a hunter, and this one can be killed. The server decides what comes and what it does; everyone sees
## it. The pests themselves are in pest.gd, the place in night_garden.gd.

const WAVES := 5
const FIRST_BREAK := 5.0
const BREAK := 28.0
const POT_FULL := 100.0
const POT_REST := 25.0  # what the pot gains in a break
const POUR := 40.0  # what it takes to bring everyone back when nobody is left standing
const POUR_AFTER := 3.5
const RAISE_REACH := 3.6
const RAISE_WITHIN := 10.0  # seconds between your drawing and the ghost's
const RAISED_HEALTH := 60.0
const MOST_LOOT := 4
const DAWN_COINS := 40
const BUY_REACH := 1.5
const PRICES := [15, 15, 6, 10]  # two wands for the night, a handful of Snapjaw seeds, a healing brew
const SOUL := Color(0.65, 0.85, 1.0)
const BOSSES: Array[String] = ["wolf", "bouncer", "gunslinger", "shade", "wraith", "lion"]
const FIRE: Array[String] = ["fireball", "spice"]
const BLAZE := {"reach": 4.0, "damage": 13.0, "lasts": 4.0}

var game: Game
var first := 1  # the wave to begin with; --night=5 skips to the boss
var wave := 0
var parade: Array[String] = []  # --bosses: nothing but these, one after the other. The host's only
var pot := POT_FULL
var resting := false  # between two waves, when the cart is open
var wands: Array = ["", ""]  # what the cart has
var souls := {}  # fallen mage -> the rune that brings them back
var boss: Pest

var _queue: Array[String] = []  # still in the trees
var _next := 0.0
var _left := 0.0
var _next_id := 1000
var _next_plant := 0
var _drawn := {}  # server only: fallen mage -> who drew the rune, and when
var _pouring := 0.0
var _glyphs := {}  # fallen mage -> the rune over them
var _wares: Array[Node3D] = []
var _bells := 0  # still to toll, for the wave that comes
var _next_bell := 0.0
var _next_boil := 0.0
var _arriving := false  # you are being told what is here already, so without the noise

## Whether we are out there now.
var on: bool:
	get: return _here()


func _here() -> bool:
	return game._arena_shown == Game.NIGHT


func clear() -> void:
	wave = 0
	pot = POT_FULL
	resting = false
	souls.clear()
	boss = null
	_queue.clear()
	_drawn.clear()
	_pouring = 0.0
	_left = FIRST_BREAK
	_bells = 0
	for glyph: Node3D in _glyphs.values():
		if is_instance_valid(glyph):
			glyph.queue_free()
	_glyphs.clear()
	for id: int in game.players.keys():
		if game.players[id] is Pest:
			_forget(id)
	_start_over()


func _start_over() -> void:
	_put_away()
	if on:
		(game.arena as NightGarden).show_brew(1.0)
		(game.arena as NightGarden).boil(false)
		(game.arena as NightGarden).daybreak(false)


# --- A friend who comes in while it is going on; see Game._friend_in ---

## Not into a boss fight: then they wait at the door until it is over.
func welcomes() -> bool:
	return on and game.round_active and boss == null and not game.hunt.called


## All they need to know.
func picture() -> Dictionary:
	return {"wave": wave, "pot": pot, "resting": resting, "wands": wands, "pests": pests().map(_describe)}


func _describe(p: Pest) -> Dictionary:
	return {"id": p.peer_id, "kind": p.kind, "where": p.global_position, "luck": p.luck_, "tough": p.full / Pest.KINDS[p.kind].health,
		"health": p.health, "state": p.state, "loot": p.loot}


## And on their machine, the same again.
func adopt(seen: Dictionary) -> void:
	wave = seen.wave
	pot = seen.pot
	(game.arena as NightGarden).show_brew(pot / POT_FULL)
	if seen.resting:
		_rest(seen.wands, pot)
	_arriving = true
	for one: Dictionary in seen.pests:
		_hatch(one.id, one.kind, one.where, one.luck, one.tough)
		_catch_up(one)
		if one.loot > 0:
			_bag(one.id, one.loot)
	_arriving = false


func _catch_up(one: Dictionary) -> void:
	var p: Pest = game.players[one.id]
	p.health = one.health
	p.act(one.state)


## Where they appear.
func threshold(i: int) -> Vector3:
	return game.arena.corners[i % game.arena.corners.size()]


func pests() -> Array:
	return game.players.values().filter(func(p: Player) -> bool: return p is Pest)


func mages() -> Array:
	return game.players.values().filter(func(p: Player) -> bool: return not p is Pest)


func _forget(id: int) -> void:
	var p: Player = game.players.get(id)
	if p:
		game.players.erase(id)
		p.name = "gone"
		p.queue_free()


# --- What comes, and when (server only) ---

func _physics_process(delta: float) -> void:
	if not on or game.arena == null:
		return
	_shop(delta)
	_toll(delta)
	_next_boil -= delta
	if resting and _next_boil <= 0.0:
		_next_boil = 2.6  # each runs into the next
		game.sounds.play_at("boil", Vector3.UP * 1.5, 2.0)
	if not multiplayer.is_server() or not game.round_active:
		return
	_tell_where()
	if _pouring > 0.0:
		_pouring -= delta
		if _pouring <= 0.0:
			_pour()
			return
	if wave == 0 or resting:
		_left -= delta
		if _left <= 0.0 and not game.expects_somebody():
			_server_wave(maxi(first, wave + 1))
		return
	_next -= delta
	if game.hunt.called and game.hunt.hunter and boss == null:
		_server_spawn("boss", game.hunt.hunter.global_position)
	if not _queue.is_empty() and _next <= 0.0 and pests().size() < 7 + 2 * mages().size():
		_next = randf_range(0.7, 1.7) / sqrt(mages().size())
		_server_spawn(_queue.pop_front(), _somewhere())
	if _queue.is_empty() and pests().is_empty() and not game.hunt.called:
		if wave >= (parade.size() if parade else WAVES):
			_shift_over.rpc(true)
		else:
			_server_break()


## What a wave is made of, for this many mages.
static func wave_of(number: int, mages_: int) -> Array[String]:
	var out: Array[String] = []
	var count: Dictionary = [{"imp": 4 + 2 * mages_}, {"imp": 3 + 2 * mages_, "pumpkin": 1 + mages_}, {"ghost": 1 + mages_, "imp": 3 + 2 * mages_},
		{"pumpkin": 1 + mages_, "ghost": 1 + mages_, "imp": 3 + 2 * mages_}, {"imp": 2 + 2 * mages_}][number - 1]
	for kind: String in count:
		for i in count[kind]:
			out.append(kind)
	return out


func _server_wave(number: int) -> void:
	_queue.clear()
	if parade.is_empty():
		_queue = wave_of(number, mages().size())
	_queue.shuffle()
	_next = 2.5
	var chief := not parade.is_empty() or number == WAVES
	_wave_comes.rpc(number, 0 if chief else number)  # a boss has a bell of its own
	if chief:
		game.hunt.server_call(parade[number - 1] if parade else BOSSES.pick_random())


## All six, beginning with this one.
func only_bosses(from: String) -> void:
	parade = BOSSES.duplicate()
	for i in maxi(0, BOSSES.find(from)):
		parade.append(parade.pop_front())


func _server_break() -> void:
	_left = BREAK if parade.is_empty() else 12.0
	pot = minf(POT_FULL, pot + POT_REST)
	for p: Player in mages():
		if p.down:
			_server_raise(p.peer_id, 100.0)
		p.health = 100.0
	var pool := game.wand_pool.duplicate()
	pool.shuffle()
	_rest.rpc(pool.slice(0, 2), pot)


func _somewhere() -> Vector3:
	var door: Vector3 = (game.arena as NightGarden).doors.pick_random()
	return door + door.cross(Vector3.UP).normalized() * randf_range(-1.6, 1.6)


func _server_spawn(kind: String, where: Vector3) -> void:
	_next_id += 1
	_hatch.rpc(_next_id, kind, where, randi() % 100000, 1.0 + 0.65 * (mages().size() - 1) if kind == "boss" else 1.0)


## All of them in one message, thirty times a second.
func _tell_where() -> void:
	if Engine.get_physics_frames() % 2 or game.listeners().is_empty():
		return
	var all := PackedFloat32Array()
	for p: Pest in pests():
		if p.kind != "boss":
			all.append_array([p.peer_id, p.global_position.x, p.global_position.y, p.global_position.z, p.rotation.y, p.health])
	if all.is_empty():
		return
	for id: int in game.listeners():
		_sync.rpc_id(id, Engine.get_physics_frames(), all)


# --- Hits (server only) ---

func server_act(pest: Pest, what: String) -> void:
	_act.rpc(pest.peer_id, what)


## A spell, a friend's flames or a bramble got it.
func server_hurt(pest: Pest, amount: float, critical: bool, by: Player, blast: bool) -> void:
	if pest.health <= 0.0:
		return
	var dull := pest.armoured() and not blast
	amount = pest.bears(amount, blast)
	pest.health -= amount
	_struck.rpc(pest.peer_id, dull, critical, maxf(0.0, pest.health))
	if by and not by is Pest:
		game.hunt.dealt[by.peer_id] = game.hunt.dealt.get(by.peer_id, 0.0) + amount
	if pest.health <= 0.0:
		if pest.kind == "boss":
			game.hunt.called = false
			for other: Pest in pests():  # and the rest loses heart
				if other != pest:
					_slain.rpc(other.peer_id, other.global_position, Pest.KINDS[other.kind].coins, other.loot, other.victim)
			_queue.clear()
		_slain.rpc(pest.peer_id, pest.global_position, Pest.KINDS[pest.kind].coins, pest.loot, pest.victim)


## Something got to the cauldron.
func server_harm(amount: float, from: Vector3) -> void:
	if not game.round_active or not game.arena is NightGarden:
		return
	pot = maxf(0.0, pot - amount)
	_pot_hit.rpc(pot, from)
	if pot <= 0.0:
		_shift_over.rpc(false)


func server_rob(imp: Pest, prey: Player) -> void:
	_rob.rpc(imp.peer_id, prey.peer_id)


func server_escape(imp: Pest) -> void:
	_got_away.rpc(imp.peer_id)


## Somebody fell, or left. As long as one of you stands the ghosts can be brought back.
func server_count() -> void:
	for p: Player in mages():
		if p.down and not souls.has(p.peer_id):
			_haunt.rpc(p.peer_id, Cauldron.RUNES.pick_random())
	if _pouring <= 0.0 and mages().all(func(p: Player) -> bool: return p.down):
		_pouring = POUR_AFTER


## Nobody is left: the cauldron gives what it has.
func _pour() -> void:
	if not mages().all(func(p: Player) -> bool: return p.down):
		return
	if pot <= POUR:
		pot = 0.0
		_pot_hit.rpc(pot, Vector3.UP)
		_shift_over.rpc(false)
		return
	pot -= POUR
	_poured.rpc(pot)
	for p: Player in mages():
		_server_raise(p.peer_id, 100.0)


func _server_raise(id: int, health: float) -> void:
	var p: Player = game.players[id]
	p.health = health
	p.mana = 100.0
	p.shield = 20.0
	p.shield_time = 4.0
	_drawn.erase(id)
	_risen.rpc(id)


## Two spells that meet. Fire in a friend's whirlwind sets it alight.
func server_kindle(shot: Projectile, from: Vector3, to: Vector3) -> bool:
	if not on or not shot.spell in FIRE:
		return false
	for p: Player in mages():
		if p.peer_id != shot.caster and not p.down and p.whirl_time > 0.0 and p.distance_to_segment(from, to) < 1.3:
			server_blaze(p)
			game._remove_projectile.rpc(shot.id)
			return true
	return false


func server_blaze(p: Player) -> void:
	if not on or p.whirl_time <= 0.0 or p.blaze_time > 1.0:
		return
	p.whirl_time = maxf(p.whirl_time, BLAZE.lasts)
	p.blaze_time = p.whirl_time
	game._show_burst.rpc(p.chest_position(), "fireball", 2.0)


## Lightning leaps from one chilled pest to the next.
func server_arc(from: Player, amount: float, caster: Player) -> void:
	if not on or from.slow_time <= 0.0:
		return
	var here := from
	var had := [from]
	for i in 4:
		var next: Player = null
		for foe in game.foes_of(caster.peer_id):
			if not foe in had and foe.slow_time > 0.0 and foe.global_position.distance_to(here.global_position) < 7.0 \
					and (next == null or foe.global_position.distance_to(here.global_position) < next.global_position.distance_to(here.global_position)):
				next = foe
		if next == null:
			return
		had.append(next)
		game._show_bolt.rpc(here.chest_position(), next.chest_position())
		here = next
		game._server_damage(next, amount, false, caster)


## Snapjaw seeds from the cart: they stay all night, bite hard, and open again.
func server_plant(p: Player, target: Vector3) -> void:
	_next_plant += 1
	game._spawn_zone.rpc(-_next_plant, p.peer_id, "snapjaw", game._planting_spot(p, target, Spells.DATA.snapjaw.reach), p.rotation.y, Zone.SEEDED)


# --- Bringing a friend back ---

## The ghost whose rune this mage could draw now: their own, or that of a friend close by. 0 if there is none.
func soul_near(me: Player) -> int:
	if not on or not game.round_active:
		return 0
	if me.down:
		return me.peer_id if souls.has(me.peer_id) else 0
	var best := 0
	var least := RAISE_REACH
	for id: int in souls:
		var soul: Player = game.players.get(id)
		if soul and soul.global_position.distance_to(me.global_position) < least:
			least = soul.global_position.distance_to(me.global_position)
			best = id
	return best


@rpc("any_peer", "call_local", "reliable")
func request_raise(id: int) -> void:
	if not multiplayer.is_server() or not game.round_active or not souls.has(id):
		return
	var who: Player = game.players.get(game._sender())
	var soul: Player = game.players.get(id)
	if who == null or soul == null or who is Pest or (who != soul and (who.down or who.global_position.distance_to(soul.global_position) > RAISE_REACH + 1.0)):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not _drawn.has(id):
		_drawn[id] = {}
	_drawn[id]["soul" if who == soul else "friend"] = now
	if now - _drawn[id].get("soul", -99.0) < RAISE_WITHIN and now - _drawn[id].get("friend", -99.0) < RAISE_WITHIN:
		_server_raise(id, RAISED_HEALTH)
	else:
		_half_done.rpc(id)


# --- The cart and the bell ---

## Everyone runs their own shop; the server hands over the goods.
func _shop(_delta: float) -> void:
	var me := game.local_player()
	if not resting or me == null or me.down or game.hud.is_busy():
		return
	var key := game.hud.key_name(KEY_E)
	var pressed := Input.is_action_just_pressed("swap")
	if me.global_position.distance_to(NightGarden.BELL_POST) < 1.7:
		game.keeper.tag.hang(NightGarden.BELL_POST + Vector3.UP * 3.0, key)
		if pressed:
			_request_wave.rpc_id(1)
		return
	var best := -1
	var least := BUY_REACH
	for i in PRICES.size():
		var away := ((NightGarden.WARES[i] - me.global_position) * Vector3(1, 0, 1)).length()
		if away < least and not (i < 2 and wands[i] in me.slots):
			least = away
			best = i
	if best < 0:
		return
	var can: bool = game.profile.coins >= PRICES[best]
	game.keeper.tag.hang(NightGarden.WARES[best] + Vector3.UP * 0.95, key if can else "", PRICES[best])
	if pressed and can:
		request_buy.rpc_id(1, best)
	elif pressed:
		game.sounds.play("fizzle", -4.0)


@rpc("any_peer", "call_local", "reliable")
func request_buy(which: int) -> void:
	var p: Player = game.players.get(game._sender())
	if multiplayer.is_server() and resting and p and p.can_act() and which >= 0 and which < PRICES.size() \
			and p.global_position.distance_to(NightGarden.WARES[which]) < BUY_REACH + 2.0 and not (which < 2 and wands[which] in p.slots):
		_sold.rpc(p.peer_id, which)


@rpc("any_peer", "call_local", "reliable")
func _request_wave() -> void:
	if multiplayer.is_server() and resting and _left > 1.0:
		_left = 1.0
		_rung.rpc()


# --- What everyone sees and hears ---

@rpc("authority", "call_local", "reliable")
func _hatch(id: int, kind: String, where: Vector3, luck: int, tough: float) -> void:
	var p := Pest.hatch(game, id, kind, luck)
	p.full *= tough
	p.health = p.full
	p.position = where
	p.rotation.y = atan2(where.x, where.z)
	game.players[id] = p
	game.get_node("Players").add_child(p)
	if kind == "boss":
		boss = p
	elif kind == "imp" and not _arriving:
		game.sounds.play_at("cackle", where, -5.0)


@rpc("authority", "call_remote", "unreliable")
func _sync(frame: int, all: PackedFloat32Array) -> void:
	for i in range(0, all.size() - 5, 6):
		var p := game.players.get(int(all[i])) as Pest
		if p:
			p.seen_at(frame, Vector3(all[i + 1], all[i + 2], all[i + 3]), all[i + 4])
			p.health = all[i + 5]


@rpc("authority", "call_local", "reliable")
func _act(id: int, what: String) -> void:
	var p := game.players.get(id) as Pest
	if p == null:
		return
	p.act(what)
	match what:
		"wind": game.sounds.play_at("shriek", p.chest_position(), -7.0)
		"dash": game.sounds.play_at("throw", p.chest_position(), 0.0)
		"slam": game.sounds.play_at("grunt", p.chest_position(), -7.0)


@rpc("authority", "call_local", "reliable")
func show_slam(where: Vector3) -> void:
	Effects.shockwave(game.effects, Vector3(where.x, 0.0, where.z), Color(1.0, 0.55, 0.2), 1.7)
	game.sounds.play_at("stomp", where, 0.0)


@rpc("authority", "call_local", "reliable")
func _struck(id: int, dull: bool, critical: bool, left: float) -> void:
	var p := game.players.get(id) as Pest
	if p == null:
		return
	var plated := p.armoured()
	p.health = left
	if plated and not p.armoured():  # there it goes
		Effects.burst(game.effects, p.chest_position(), Color(0.6, 0.62, 0.75), 1.4)
		game.sounds.play_at("smash", p.chest_position())
	if p.look:
		p.look.flinch()
	if dull:  # mostly off the armour
		Effects.sparks(game.effects, p.chest_position(), Color(1.0, 0.8, 0.5), Color(0.7, 0.7, 0.8), 6)
		game.sounds.play_at("clank", p.chest_position())
		return
	if critical:
		Effects.burst(game.effects, p.chest_position(), Color(1.0, 0.45, 0.15), 0.8)
		game.sounds.play_at("critical_hit", p.chest_position(), -4.0)
	if p.kind == "imp" and left > 0.0:
		game.sounds.play_at("squeak", p.chest_position(), -6.0)
	elif p.kind == "pumpkin":
		game.sounds.play_at("hit_boulder", p.chest_position(), -5.0)
	elif p.kind == "boss" and game.hunt.hunter:
		game.hunt.hunter.flinch()
		game.hunt.hunter.wound(1.0 - left / p.full)


@rpc("authority", "call_local", "reliable")
func _slain(id: int, where: Vector3, coins: int, loot: int, victim: int) -> void:
	var p := game.players.get(id) as Pest
	if p == null:
		return
	var heart := p.chest_position()
	match p.kind:
		"imp":
			Effects.burst(game.effects, heart, Color(0.8, 0.25, 0.4), 0.8)
			game.sounds.play_at("squeak", heart, 0.0)
		"pumpkin":
			var pieces := Pot.new()  # comes apart like the ones at home
			pieces.pumpkin = true
			game.effects.add_child(pieces)
			pieces.global_position = where + Vector3.UP * 0.4
			pieces.shatter(game.effects)
			pieces.queue_free()
			Effects.burst(game.effects, heart, Color(1.0, 0.55, 0.15), 1.3)
			game.sounds.play_at("smash", heart, 2.0)
		"ghost":
			SpellLooks.impact(game.effects, heart, "soul_drain", 1.1)
			game.sounds.play_at("moan", heart)
		"boss":
			Effects.burst(game.effects, heart, Color(1.0, 0.8, 0.3), 2.6)
			Effects.shockwave(game.effects, where, Color(1.0, 0.8, 0.3), 6.0)
			game.sounds.play_at("boom", heart, 2.0)
			boss = null
			game.hunt.over()
		_:
			_come_apart(p, heart)
	_forget(id)
	if victim == multiplayer.get_unique_id():
		coins += loot
	game.keeper.spill(heart, coins)


## Whatever only lives on the Monkey Road; see climb.gd.
func _come_apart(_p: Pest, _heart: Vector3) -> void:
	pass


## Every machine shows the grab; the one who is robbed says how much there was.
@rpc("authority", "call_local", "reliable")
func _rob(imp: int, prey: int) -> void:
	var p: Player = game.players.get(prey)
	if p == null:
		return
	Effects.glint(game.effects, p.chest_position())
	game.sounds.play_at("cackle", p.chest_position())
	if prey == multiplayer.get_unique_id():
		var coins := mini(MOST_LOOT, game.profile.coins)
		if coins > 0 and game.profile.spend(coins):
			_robbed.rpc_id(1, imp, coins)


@rpc("any_peer", "call_local", "reliable")
func _robbed(imp: int, coins: int) -> void:
	var p := game.players.get(imp) as Pest
	if multiplayer.is_server() and p and p.victim == game._sender() and p.loot == 0:
		_bag.rpc(imp, clampi(coins, 1, MOST_LOOT))
		p.bolt()


@rpc("authority", "call_local", "reliable")
func _bag(imp: int, coins: int) -> void:
	var p := game.players.get(imp) as Pest
	if p:
		p.loot = coins
		p.look.carry(coins)


@rpc("authority", "call_local", "reliable")
func _got_away(imp: int) -> void:
	var p: Player = game.players.get(imp)
	if p:
		game.sounds.play_at("cackle", p.chest_position(), 3.0)
		Effects.burst(game.effects, p.chest_position(), Color(0.2, 0.15, 0.25), 0.7)
		_forget(imp)


@rpc("authority", "call_local", "reliable")
func _pot_hit(left: float, from: Vector3) -> void:
	pot = left
	(game.arena as NightGarden).show_brew(pot / POT_FULL)
	var rim := (from * Vector3(1, 0, 1)).limit_length(0.9) + Vector3.UP * 1.3
	Effects.burst(game.effects, rim, (game.arena as NightGarden).brew[0].albedo_color, 0.7)
	game.sounds.play_at("gong", rim, 3.0)


@rpc("authority", "call_local", "reliable")
func _wave_comes(number: int, tolls: int) -> void:
	wave = number
	if number == 3:
		game.did("night")
	resting = false
	_put_away()
	(game.arena as NightGarden).open_cart(false)
	(game.arena as NightGarden).boil(false)
	_bells = tolls
	_next_bell = 0.0


## It tolls as often as the number of the wave.
func _toll(delta: float) -> void:
	_next_bell -= delta
	if _bells > 0 and _next_bell <= 0.0:
		_bells -= 1
		_next_bell = NightBell.BEAT
		(game.arena as NightGarden).bell.ring()
		game.sounds.play_at("toll", NightGarden.BELL_POST + Vector3.UP * 2.0, 2.0)


@rpc("authority", "call_local", "reliable")
func _rung() -> void:
	(game.arena as NightGarden).bell.ring()
	game.sounds.play_at("chime", NightGarden.BELL_POST + Vector3.UP * 2.0)


@rpc("authority", "call_local", "reliable")
func _rest(for_sale: Array, left: float) -> void:
	resting = true
	wands = for_sale
	pot = left
	var garden := game.arena as NightGarden
	garden.show_brew(pot / POT_FULL)
	garden.open_cart(true)
	garden.boil(true)
	garden.erupt(game.effects)
	game.sounds.play_at("boom", Vector3.UP * 1.5, -5.0)
	game.sounds.play("chime", -4.0)
	_next_boil = 0.0
	_put_away()
	for i in PRICES.size():
		var ware := Node3D.new()
		ware.position = NightGarden.WARES[i]
		game.arena.add_child(ware)
		if i < 2:
			Wands.build(ware, wands[i])
			ware.rotation_degrees = Vector3(0, 30, 62)
			ware.position.y += 0.12
			ware.scale = Vector3.ONE * 1.25
		else:
			Items.build(ware, "seed" if i == 2 else "potion")
			ware.position.y += 0.14
			ware.scale = Vector3.ONE * 1.6
		_wares.append(ware)
	Effects.burst(game.effects, NightGarden.WARES[1] + Vector3.UP * 0.5, Color(1.0, 0.7, 0.35), 1.0)


func _put_away() -> void:
	for ware in _wares:
		if is_instance_valid(ware):
			ware.queue_free()
	_wares.clear()


@rpc("authority", "call_local", "reliable")
func _sold(id: int, which: int) -> void:
	var p: Player = game.players.get(id)
	if p == null:
		return
	if id == multiplayer.get_unique_id():
		game.profile.spend(PRICES[which])
		game.sounds.play("coin", -4.0)
	if which < 2:
		p.take_wand(wands[which], p.slot if p.wand == "" or not "" in p.slots else p.slots.find(""))
	else:
		var item := "seed" if which == 2 else "potion"
		p.hold_item(item, Items.uses(item))
	game.sounds.play_at("pickup", p.chest_position())
	Effects.burst(game.effects, NightGarden.WARES[which] + Vector3.UP * 0.3, Color(1.0, 0.8, 0.4), 0.6)


@rpc("authority", "call_local", "reliable")
func _haunt(id: int, rune: String) -> void:
	souls[id] = rune
	_drop_glyph(id)
	var glyph := MeshInstance3D.new()
	glyph.mesh = Effects.glyph(Spells.shape_points(rune), SOUL, 0.85)
	glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(glyph)
	_glyphs[id] = glyph


func _drop_glyph(id: int) -> void:
	if is_instance_valid(_glyphs.get(id)):
		_glyphs[id].queue_free()
	_glyphs.erase(id)


## They went home.
func forget_soul(id: int) -> void:
	souls.erase(id)
	_drawn.erase(id)
	_drop_glyph(id)


## One of the two has drawn it.
@rpc("authority", "call_local", "reliable")
func _half_done(id: int) -> void:
	var soul: Player = game.players.get(id)
	if soul == null or not is_instance_valid(_glyphs.get(id)):
		return
	var glyph: MeshInstance3D = _glyphs[id]
	glyph.mesh = Effects.glyph(Spells.shape_points(souls[id]), Color(1.0, 0.8, 0.35), 0.85)
	Effects.burst(game.effects, glyph.global_position, Color(1.0, 0.8, 0.35), 0.6)
	game.sounds.play_at("ready", glyph.global_position)
	await get_tree().create_timer(RAISE_WITHIN).timeout
	if is_instance_valid(glyph) and souls.has(id):
		glyph.mesh = Effects.glyph(Spells.shape_points(souls[id]), SOUL, 0.85)


@rpc("authority", "call_local", "reliable")
func _risen(id: int) -> void:
	souls.erase(id)
	_drop_glyph(id)
	var p: Player = game.players.get(id)
	if p:
		p.get_up()
		Effects.burst(game.effects, p.chest_position(), SOUL, 1.6)
		Effects.shockwave(game.effects, p.global_position, SOUL, 2.6)
		game.sounds.play_at("heal", p.chest_position())


@rpc("authority", "call_local", "reliable")
func _poured(left: float) -> void:
	pot = left
	(game.arena as NightGarden).show_brew(pot / POT_FULL)
	Effects.burst(game.effects, Vector3.UP * 1.6, Color(0.4, 1.0, 0.5), 3.0)
	Effects.shockwave(game.effects, Vector3.ZERO, Color(0.4, 1.0, 0.5), 9.0)
	game.sounds.play_at("potion", Vector3.UP, 4.0)


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	for id: int in _glyphs:
		var glyph: Node3D = _glyphs[id]
		var soul: Player = game.players.get(id)
		if soul and eye and is_instance_valid(glyph):
			glyph.global_position = soul.global_position + Vector3.UP * (2.9 + sin(Time.get_ticks_msec() / 500.0) * 0.06)
			glyph.rotation = Vector3(0, eye.global_rotation.y, 0)


## Dawn, or an empty pot.
@rpc("authority", "call_local", "reliable")
func _shift_over(won: bool) -> void:
	game.round_active = false
	game.match_over = true
	game.hunt.over()
	resting = false
	(game.arena as NightGarden).boil(false)
	_bells = 0
	_put_away()
	souls.clear()
	for id: int in _glyphs.keys():
		_drop_glyph(id)
	for p: Player in mages():
		p.cancel_stroke()
	game.keeper.refill()
	if won:
		for p: Player in mages():
			p.health = 100.0
		(game.arena as NightGarden).daybreak(true)
		game.sounds.play("rooster", -3.0)
		game.sounds.play("win", -6.0)
		game.earn(DAWN_COINS)
		if first == 1 and parade.is_empty():
			game.profile.win(Game.NIGHT)
	else:
		for p: Pest in pests():
			p.act("gloat")
		Effects.burst(game.effects, Vector3.UP * 1.2, Color(1.0, 0.35, 0.15), 3.0)
		game.sounds.play_at("boom", Vector3.UP, 2.0)
		game.sounds.play("lose", -5.0)
	game._open_gates()
