class_name LairKeeper
extends Node
## Runs the lair: portals you walk into, the shop, your wand rack, the borrowed wands downstairs,
## and everything that pays: the cauldron and pots.

const PORTAL_REACH := 0.95
const CROWD_REACH := 1.9  # with friends over, or you would push each other out
const SHOP_REACH := 1.9
const RACK_REACH := 1.5
const ALTAR_REACH := 1.75
const BOOK_REACH := 1.9

var game: Game
var tag := WoodenTag.new()

var cauldron: Cauldron
var book: Spellbook
var slate: FriendSlate
var garden: Garden
var places := {}  # name -> LairPlace: the tables, the pit, the track, the tower and the sea
var seat: GameTable  # the last thing you sat down at
var address := ""  # the last friend you wrote down

var _broken := {}  # pots smashed since your last duel

var _trying := {}  # clothes you are trying on: kind -> id
var _at := -1  # the tailor's stand you are at

var waiting := {}  # who -> the portal they stand in, waiting for the other
var _standing := ""  # the one you stand in
var _hum := 0.0
var _armed := false  # you must step away from a portal before one works again
var _names: Array = Profile.PRICES.keys()


func _ready() -> void:
	add_child(tag)


## Somebody came or went: step out of a portal and in again, so nobody is whisked off by surprise.
func start_over() -> void:
	waiting.clear()
	_standing = ""
	_armed = false


## Called when you arrive.
func open() -> void:
	waiting.clear()
	_standing = ""
	_armed = false
	_trying.clear()
	_at = -1
	_restock()
	_fill_room()
	_show_off()


## A new trophy makes itself heard when you get home.
func _show_off() -> void:
	var lair: Lair = game.arena
	var fresh := game.profile.fresh.duplicate()
	game.profile.fresh.clear()
	for i in fresh:
		await get_tree().create_timer(0.9).timeout
		if game.arena != lair:
			return
		var where: Vector3 = lair.trophies[i].global_position + Vector3.UP * 0.3
		SpellLooks.twinkle(game.effects, where, Color(1.0, 0.75, 0.3), 1.1)
		game.sounds.play_at("critical", where)


func _physics_process(delta: float) -> void:
	var me := game.local_player()
	tag.rest()
	if game.in_lair and game.together():
		_hum_portals(delta)
	if me == null or game.hud.is_busy():
		return
	_mark_stand(me)
	if not game.in_lair:
		return
	if me.global_position.y > Lair.CELLAR / 2.0 and me.slots != game.profile.loadout:
		me.equip(game.profile.loadout, me.slot)
		game.tell_friend(_outfit())
	var pressed := Input.is_action_just_pressed("swap")
	var lair: Lair = game.arena
	var i := _looked_at(me, lair.shop, SHOP_REACH + 0.9, SHOP_REACH)
	_choose(lair.shop, i)
	_choose(lair.rack, _looked_at(me, lair.rack, RACK_REACH + 0.8, RACK_REACH) if i < 0 else -1)
	if i >= 0:
		_visit_shop(me, i, pressed)
	else:
		i = _looked_at(me, lair.rack, RACK_REACH + 0.8, RACK_REACH)
		if i >= 0:
			_visit_rack(me, i, pressed)
	_visit_tailor(me, pressed)
	_visit_book(me, pressed)
	_visit_friends(me, pressed)
	_visit_world_stone(me, pressed)
	garden.visit(me, pressed, tag, _key())
	for place: LairPlace in places.values():
		place.visit(me, pressed, tag, _key())
	_visit_portals(me)  # last, as this may leave the lair


func _visit_portals(me: Player) -> void:
	var at := ""
	var near := false
	for portal in Lair.PORTALS:
		var away: Vector3 = me.global_position - portal.where
		if absf(away.y) > 2.0:
			continue
		var distance := Vector2(away.x, away.z).length()
		var reach := CROWD_REACH if game.together() else PORTAL_REACH
		near = near or distance < reach + 0.6
		if distance < reach:
			at = portal.to
	if near and not _armed:
		return
	_armed = true
	if at != "" and not game.together():
		_armed = false
		game.enter_portal(at)
	elif at != _standing:
		_standing = at
		game.step_into(at)


## A portal with one of you in it calls the other.
func _hum_portals(delta: float) -> void:
	_hum -= delta
	if _hum > 0.0:
		return
	_hum = 1.1
	for portal in Lair.PORTALS:
		if portal.to in waiting.values():
			var color := Lair.portal_color(portal.to, game.arena_choice)
			Effects.shockwave(game.effects, portal.where, color, 1.9)
			Effects.burst(game.effects, portal.where + Vector3.UP * 3.4, color, 0.7)
			game.sounds.play_at("portal", portal.where + Vector3.UP, -3.0)


func is_reading() -> bool:
	return is_instance_valid(seat) and seat.seated or (is_instance_valid(book) and book.reading) or (is_instance_valid(slate) and slate.reading)


## At some seats you look over your own shoulder.
func shows_you() -> bool:
	return is_instance_valid(seat) and seat.seated and seat.over_shoulder


## A wand lying about, in a duel or downstairs.
func _mark_stand(me: Player) -> void:
	var stand := game.stand_near(me.global_position, Player.SWAP_RANGE)
	if game.round_active and stand >= 0 and game.stands[stand].wand != me.wand:
		tag.hang(game.stands[stand].global_position + Vector3.UP * (2.1 + game.stands[stand].lift), _key())


const SPOTS := {"teacher": [Vector3(-2.95, 0, -3.9), 0.0], "tavern": [Vector3(-42.0, 0, -57.0), 90.0], "cards": [Vector3(-55.8, 0, -60.0), 0.0], "dice": [Vector3(-54.5, 0, -51.2), 30.0], "tower": [Vector3(-15.6, 0, -9.6), 180.0], "loft": [Vector3(-15.6, 16.05, -0.4), 0.0],
	"cliffs": [Vector3(0, 13.5, -88.0), 0.0], "beach": [Vector3(6.0, 0.1, -106.0), 0.0], "jetty": [Vector3(16.0, 0.6, -121.0), 0.0], "skerry": [Vector3(-6.0, 1.2, -166.0), 0.0], "pit": [Vector3(-46.6, 0, -59.6), -35.0], "snails": [Vector3(-44.0, 0, -53.4), 180.0], "sink": [Vector3(-57.6, 0, -57.6), 90.0]}


## --visit=tavern: straight there, for whoever does not feel like walking.
func drop_at(where: String) -> void:
	var spot: Array = SPOTS.get(where, SPOTS.tavern)
	game.local_player().jump_to(spot[0])
	game.local_player().rotation.y = deg_to_rad(spot[1])


## On the host: a spell landed somewhere, or went from here to there. Is there anything out at sea that minds?
func server_struck(from: Vector3, to: Vector3, reach: float, by: int, spell: String) -> void:
	if game.in_lair and places.has("sea"):
		places.sea.struck(from, to, reach, by, spell)


## On the host: this would be the end of somebody. Out at sea that means a swim.
func server_washed(who: Player, harm: float) -> bool:
	return places.has("sea") and who.health - harm <= 0.0 and places.sea.wash(who)


func _key() -> String:
	return game.hud.key_name(KEY_E)


## The stone beside the duel portal: turns it to the next arena, for everyone here.
func _visit_world_stone(me: Player, pressed: bool) -> void:
	(game.arena as Lair).show_world(game.arena_choice)
	if me.global_position.distance_to(Lair.WORLD_STONE) > 1.6:
		return
	tag.hang(Lair.WORLD_STONE + Vector3.UP * 2.2, _key())
	if pressed:
		game.point_portal((game.arena_choice + 1) % Game.LAIR)


## The altar. Its bowl: light it to let friends in, put it out to be alone, or to leave if you are the guest.
## Its rune stone: write or read an address.
func _visit_friends(me: Player, pressed: bool) -> void:
	var lit := game.is_hosting() or game.together()
	(game.arena as Lair).light_altar(lit, not game.steam.callers.is_empty() and not game.together())
	var to_bowl := me.global_position.distance_to(Lair.BOWL)
	var to_stone := me.global_position.distance_to(Vector3(Lair.SLATE.x, 0, Lair.SLATE.z))
	if minf(to_bowl, to_stone) > ALTAR_REACH:
		return
	if to_bowl < to_stone:
		tag.hang(Lair.BOWL + Vector3.UP * (2.4 if lit else 1.9), _key())
		if pressed:
			game.sounds.play("fizzle" if lit else "hit_fireball", -10.0)
			if game.visiting():
				game.part()
			elif lit:
				game.stop_hosting()
			else:
				game.host()
				Effects.shockwave(game.effects, Lair.ALTAR, Lair.ALTAR_COLOR, 2.4)
	else:
		tag.hang(Lair.SLATE + Vector3(0, 0.95, 0.35), _key())
		if pressed and Time.get_ticks_msec() - slate.closed_at > 200:
			me.cancel_stroke()
			slate.open()


func _visit_book(me: Player, pressed: bool) -> void:
	if me.global_position.distance_to(Lair.DESK) > BOOK_REACH:
		return
	tag.hang(Lair.DESK + Vector3.UP * 2.1, _key())
	if pressed and Time.get_ticks_msec() - book.closed_at > 200:
		me.cancel_stroke()
		book.open(me.wand)


func _visit_shop(me: Player, i: int, pressed: bool) -> void:
	var wand: String = _names[i]
	var price: int = Profile.PRICES[wand]
	if wand in game.profile.owned:
		return
	var over: Vector3 = (game.arena as Lair).shop[i].global_position + Vector3.UP * 2.75
	if game.profile.coins < price:
		tag.hang(over, "", price, true)
		if pressed:
			game.sounds.play("fizzle", -4.0)
		return
	tag.hang(over, _key(), price, true)
	if pressed and game.profile.buy(wand):
		game.sounds.play("coin", -4.0)
		game.sounds.play("pickup", -4.0)
		Effects.burst(game.effects, (game.arena as Lair).shop[i].global_position + Vector3.UP * 0.6, Wands.DATA[wand].color, 0.9)
		var carried := wand in game.profile.loadout
		me.equip(game.profile.loadout, game.profile.loadout.find(wand) if carried else me.slot)
		game.tell_friend(_outfit())
		_restock()


## Walking up to something puts it on, so you can look in the mirror. Leaving the room takes off
## whatever you have not bought.
func _visit_tailor(me: Player, pressed: bool) -> void:
	var lair: Lair = game.arena
	var inside := me.global_position.y > -1.0 and me.global_position.z > Lair.ROOM.position.y - 0.4
	lair.mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if inside else SubViewport.UPDATE_DISABLED
	if not inside:
		_at = -1
		_choose(lair.wardrobe, -1)
		if not _trying.is_empty():
			_trying.clear()
			_dress(me)
		return
	_visit_mirror(me, pressed)
	var i := _looked_at(me, lair.wardrobe, 2.1, 1.2)
	var arrived := i != _at
	_at = i
	_choose(lair.wardrobe, i)
	if i < 0:
		return
	var id := lair.wardrobe[i].id
	var data: Dictionary = Outfits.DATA[id]
	if arrived:
		_trying[data.kind] = id
		_dress(me)
	var over := lair.wardrobe[i].global_position + Vector3.UP * 2.5
	if id in game.profile.clothes:
		tag.hang(over, _key(), 0, true)
		if pressed:
			game.profile.wear(id)
			game.sounds.play("pickup", -8.0)
	elif game.profile.coins < data.price:
		tag.hang(over, "", data.price, true)
		if pressed:
			game.sounds.play("fizzle", -4.0)
		return
	else:
		tag.hang(over, _key(), data.price, true)
		if pressed and game.profile.buy_clothes(id):
			game.sounds.play("coin", -4.0)
			game.sounds.play("pickup", -4.0)
			Effects.burst(game.effects, me.chest_position(), Color(1.0, 0.85, 0.5), 0.9)
	if pressed:
		_trying.erase(data.kind)
		_dress(me)
		_restock()


## The mirror shows you who you are. E: who else you could be.
func _visit_mirror(me: Player, pressed: bool) -> void:
	if me.global_position.distance_to(Lair.MIRROR) > 1.5:
		return
	tag.hang(Lair.MIRROR + Vector3(0, 3.1, -0.8), _key())
	if pressed:
		game.profile.become(Animals.next(me.model.animal))
		_dress(me)
		game.sounds.play("potion", -6.0)
		Effects.burst(game.effects, me.chest_position(), Color(0.75, 0.6, 1.0), 1.3)


func _dress(me: Player) -> void:
	me.model.dress(_outfit())
	game.tell_friend(_outfit())


## What you have on, trying on included.
func _outfit() -> Dictionary:
	var outfit := game.profile.outfit.duplicate()
	outfit.merge(_trying, true)
	return outfit


func _visit_rack(me: Player, i: int, pressed: bool) -> void:
	var wand: String = _names[i]
	if not wand in game.profile.owned:
		return
	tag.hang((game.arena as Lair).rack[i].global_position + Vector3(-0.3, 2.15, 0), _key(), 0, true)
	var into := me.slots.find(wand)
	if into >= 0:
		if pressed:
			game.profile.carry("", into)
	else:
		into = me.slot if me.wand == "" or not "" in me.slots else me.slots.find("")
		if pressed:
			game.profile.carry(wand, into)
	if pressed:
		me.equip(game.profile.loadout, into)
		game.tell_friend(_outfit())
		game.sounds.play("pickup", -4.0)
		_restock()


func _restock() -> void:
	var lair: Lair = game.arena
	for i in _names.size():
		var wand: String = _names[i]
		var mine := wand in game.profile.owned
		lair.shop[i].hold("" if mine else wand)
		lair.rack[i].hold(wand if mine and not wand in game.profile.loadout else "")
	lair.show_trophies(game.profile.wins)
	for sum in lair.slates:
		sum.text = str(game.profile.coins)
	for stand in lair.wardrobe:
		stand.show_state(stand.id in game.profile.clothes, stand.id in game.profile.outfit.values())


## Pots come back after a finished duel, not each time you walk in.
func refill() -> void:
	_broken.clear()


func _fill_room() -> void:
	var lair: Lair = game.arena
	for old in get_tree().get_nodes_in_group("lair_things"):
		old.free()
	cauldron = Cauldron.new()
	cauldron.game = game
	cauldron.liquid = lair.brew[0]
	cauldron.light = lair.brew[1]
	cauldron.position = Lair.CAULDRON
	cauldron.add_to_group("lair_things")
	lair.add_child(cauldron)
	slate = FriendSlate.new()
	slate.game = game
	slate.position = Lair.SLATE
	slate.add_to_group("lair_things")
	lair.add_child(slate)
	book = Spellbook.new()
	book.game = game
	book.position = Lair.DESK + Vector3(0, 1.06, 0)
	book.rotation_degrees = Vector3(32, 180, 0)
	book.add_to_group("lair_things")
	lair.add_child(book)
	garden = Garden.new()
	garden.game = game
	garden.add_to_group("lair_things")
	lair.add_child(garden)
	places.clear()
	for place: LairPlace in [TableCards.new(), TableDice.new(), HenPit.new(), SnailRace.new(), DishSink.new(), Taproom.new(), Observatory.new(), Teacher.new(), Seaside.new(), Fishing.new()]:
		place.game = game
		lair.add_child(place)
		places[place.place] = place
	var smashable := lair.pots + lair.pumpkins
	for i in smashable.size():
		if not _broken.has(i):
			var pot := Pot.new()
			pot.kind = i
			pot.pumpkin = i >= lair.pots.size()
			pot.position = smashable[i]
			pot.add_to_group("lair_things")
			lair.add_child(pot)


## Breaks every pot this close to where a spell landed, for everyone who is here.
func smash(where: Vector3, reach: float) -> void:
	if game.in_lair:
		game._smash.rpc(where, reach)


func break_pots(where: Vector3, reach: float) -> void:
	if not game.in_lair:
		return
	for pot: Pot in get_tree().get_nodes_in_group("pots"):
		if not pot.is_queued_for_deletion() and (pot.global_position + Vector3.UP * 0.35).distance_to(where) < reach:
			_broken[pot.kind] = true
			pot.shatter(game.effects)
			game.sounds.play_at("smash", pot.global_position)
			if randf() < 0.65:
				spill(pot.global_position + Vector3.UP * 0.5, randi_range(1, 4))
			pot.queue_free()


## Coins fountain out and land on the floor around.
func spill(from: Vector3, count: int) -> void:
	var turn := randf() * TAU
	for i in count:
		var angle := turn + TAU * i / count
		_drop_coin(from, Vector3(sin(angle) * 1.8, randf_range(3.5, 5.0), cos(angle) * 1.8))


func _drop_coin(where: Vector3, velocity: Vector3) -> void:
	var coin := Coin.new()
	coin.game = game
	coin.velocity = velocity
	coin.position = where
	coin.add_to_group("lair_things")
	game.arena.add_child(coin)


## Shows which of a row you would get.
func _choose(stands: Array, which: int) -> void:
	for i in stands.size():
		stands[i].chosen = i == which
		stands[i].others = which >= 0 and i != which


## Of a row of things: the one your mage faces, so turning is enough to choose. Not what the crosshair is on: that hangs
## over your shoulder, and walking straight up to something would get you the one beside it. Facing none, the nearest.
func _looked_at(me: Player, stands: Array, reach: float, near: float) -> int:
	var eye := me.global_position
	var way := -me.global_basis.z
	var best := -1
	var least := 0.6
	for i in stands.size():
		var where: Vector3 = stands[i].global_position
		if absf(me.global_position.y - where.y) < 2.0 and LairPlace.flat(me.global_position, where) < reach:
			var off := Vector2(way.x, way.z).angle_to(Vector2(where.x - eye.x, where.z - eye.z))
			if absf(off) < least:
				least = absf(off)
				best = i
	return best if best >= 0 else _nearest(me, stands, near)


func _nearest(me: Player, stands: Array, reach: float) -> int:
	var best := -1
	for i in stands.size():
		var away: Vector3 = me.global_position - stands[i].global_position
		if absf(away.y) < 2.0 and Vector2(away.x, away.z).length() < reach:
			reach = Vector2(away.x, away.z).length()
			best = i
	return best
