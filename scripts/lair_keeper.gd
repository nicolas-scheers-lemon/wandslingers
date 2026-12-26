class_name LairKeeper
extends Node
## Runs the lair: portals you walk into, the shop, your wand rack, the borrowed wands downstairs,
## and everything that pays: the cauldron, pots and loose coins.

const PORTAL_REACH := 0.95
const SHOP_REACH := 1.9
const RACK_REACH := 1.5
const BOOK_REACH := 1.9

var game: Game
var tag := WoodenTag.new()

var cauldron: Cauldron
var book: Spellbook
var slate: FriendSlate
var address := ""  # the last friend you wrote down

var _broken := {}  # pots smashed since your last duel
var _taken := {}  # loose coins picked up since then
var _scattered: Array = []  # where the loose coins are this time

var _trying := {}  # clothes you are trying on: kind -> id
var _at := -1  # the tailor's stand you are at

var _armed := false  # you must step away from a portal before one works again
var _names: Array = Profile.PRICES.keys()


func _ready() -> void:
	add_child(tag)


## Called when you arrive.
func open() -> void:
	_armed = false
	_trying.clear()
	_at = -1
	_restock()
	_fill_room()


func _physics_process(_delta: float) -> void:
	var me := game.local_player()
	tag.rest()
	if me == null or game.hud.is_busy():
		return
	_mark_stand(me)
	if not game.in_lair:
		return
	if me.global_position.y > Lair.CELLAR / 2.0 and me.slots != game.profile.loadout:
		me.equip(game.profile.loadout, me.slot)
	var pressed := Input.is_action_just_pressed("swap")
	var lair: Lair = game.arena
	var i := _nearest(me, lair.shop, SHOP_REACH)
	if i >= 0:
		_visit_shop(me, i, pressed)
	else:
		i = _nearest(me, lair.rack, RACK_REACH)
		if i >= 0:
			_visit_rack(me, i, pressed)
	_visit_tailor(me, pressed)
	_visit_book(me, pressed)
	_visit_friends(me, pressed)
	_visit_portals(me)  # last, as this may leave the lair


func _visit_portals(me: Player) -> void:
	for portal in Lair.PORTALS:
		var away: Vector3 = me.global_position - portal.where
		if absf(away.y) > 2.0:
			continue
		var distance := Vector2(away.x, away.z).length()
		if distance < PORTAL_REACH + 0.6 and not _armed:
			return
		if distance < PORTAL_REACH:
			_armed = false
			game.enter_portal(portal.to)
			return
	_armed = true


func is_reading() -> bool:
	return (is_instance_valid(book) and book.reading) or (is_instance_valid(slate) and slate.reading)


## A wand lying about, in a duel or downstairs.
func _mark_stand(me: Player) -> void:
	var stand := game.stand_near(me.global_position, Player.SWAP_RANGE)
	if game.round_active and stand >= 0 and game.stands[stand].wand != me.wand:
		tag.hang(game.stands[stand].global_position + Vector3.UP * (2.1 + game.stands[stand].lift), _key())


func _key() -> String:
	return game.hud.key_name(KEY_E)


## The signal fire: light it, change where you will meet, put it out. The slate: write or read an address.
func _visit_friends(me: Player, pressed: bool) -> void:
	var lair: Lair = game.arena
	lair.beacon_fire.visible = game.is_hosting()
	for i in lair.beacon.size():
		lair.beacon[i].visible = i == game.arena_choice
		lair.beacon[i].rotation.y += 0.03
	if me.global_position.distance_to(Lair.BEACON) < 1.8:
		tag.hang(Lair.BEACON + Vector3.UP * (3.3 if game.is_hosting() else 2.1), _key())
		if pressed:
			if not game.is_hosting():
				game.choose_arena(0)
				game.host()
			elif game.arena_choice < Game.LAIR - 1:
				game.choose_arena(game.arena_choice + 1)
			else:
				game.stop_hosting()
			game.sounds.play("hit_fireball" if game.is_hosting() else "fizzle", -10.0)
	elif me.global_position.distance_to(Vector3(Lair.SLATE.x, 0, Lair.SLATE.z)) < 1.7:
		tag.hang(Lair.SLATE + Vector3(0, 1.05, 0.1), _key())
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
	var over: Vector3 = (game.arena as Lair).shop[i].global_position + Vector3.UP * 1.45
	if game.profile.coins < price:
		tag.hang(over, "", price)
		if pressed:
			game.sounds.play("fizzle", -4.0)
		return
	tag.hang(over, _key(), price)
	if pressed and game.profile.buy(wand):
		game.sounds.play("coin", -4.0)
		game.sounds.play("pickup", -4.0)
		Effects.burst(game.effects, (game.arena as Lair).shop[i].global_position + Vector3.UP * 0.6, Wands.DATA[wand].color, 0.9)
		var carried := wand in game.profile.loadout
		me.equip(game.profile.loadout, game.profile.loadout.find(wand) if carried else me.slot)
		_restock()


## Walking up to something puts it on, so you can look in the mirror. Leaving the room takes off
## whatever you have not bought.
func _visit_tailor(me: Player, pressed: bool) -> void:
	var lair: Lair = game.arena
	var inside := me.global_position.y > -1.0 and me.global_position.z > Lair.ROOM.position.y - 0.4
	lair.mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if inside else SubViewport.UPDATE_DISABLED
	if not inside:
		_at = -1
		if not _trying.is_empty():
			_trying.clear()
			_dress(me)
		return
	var i := _nearest(me, lair.wardrobe, 1.2)
	var arrived := i != _at
	_at = i
	if i < 0:
		return
	var id := lair.wardrobe[i].id
	var data: Dictionary = Outfits.DATA[id]
	if arrived:
		_trying[data.kind] = id
		_dress(me)
	var over := lair.wardrobe[i].global_position + Vector3.UP * 2.5
	if id in game.profile.clothes:
		tag.hang(over, _key())
		if pressed:
			game.profile.wear(id)
			game.sounds.play("pickup", -8.0)
	elif game.profile.coins < data.price:
		tag.hang(over, "", data.price)
		if pressed:
			game.sounds.play("fizzle", -4.0)
		return
	else:
		tag.hang(over, _key(), data.price)
		if pressed and game.profile.buy_clothes(id):
			game.sounds.play("coin", -4.0)
			game.sounds.play("pickup", -4.0)
			Effects.burst(game.effects, me.chest_position(), Color(1.0, 0.85, 0.5), 0.9)
	if pressed:
		_trying.erase(data.kind)
		_dress(me)
		_restock()


func _dress(me: Player) -> void:
	var outfit := game.profile.outfit.duplicate()
	outfit.merge(_trying, true)
	me.model.dress(outfit)


func _visit_rack(me: Player, i: int, pressed: bool) -> void:
	var wand: String = _names[i]
	if not wand in game.profile.owned:
		return
	tag.hang((game.arena as Lair).rack[i].global_position + Vector3(-0.3, 1.95, 0), _key())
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
		game.sounds.play("pickup", -4.0)
		_restock()


func _restock() -> void:
	var lair: Lair = game.arena
	for i in _names.size():
		var wand: String = _names[i]
		var mine := wand in game.profile.owned
		lair.shop[i].hold("" if mine else wand)
		lair.rack[i].hold(wand if mine and not wand in game.profile.loadout else "")
	for sum in lair.slates:
		sum.text = str(game.profile.coins)
	for stand in lair.wardrobe:
		stand.show_state(stand.id in game.profile.clothes, stand.id in game.profile.outfit.values())


## Pots and loose coins come back after a finished duel, not each time you walk in.
func refill() -> void:
	_broken.clear()
	_taken.clear()
	_scattered.clear()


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
	for i in lair.pots.size():
		if not _broken.has(i):
			var pot := Pot.new()
			pot.kind = i
			pot.position = lair.pots[i]
			pot.add_to_group("lair_things")
			lair.add_child(pot)
	if _scattered.is_empty():
		_scattered = range(lair.loose_coins.size())
		_scattered.shuffle()
		_scattered.resize(5)
	for i: int in _scattered:
		if not _taken.has(i):
			_drop_coin(lair.loose_coins[i] + Vector3.UP * 0.4, Vector3.ZERO).picked_up = func() -> void: _taken[i] = true


## Breaks every pot this close to where a spell landed.
func smash(where: Vector3, reach: float) -> void:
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


func _drop_coin(where: Vector3, velocity: Vector3) -> Coin:
	var coin := Coin.new()
	coin.game = game
	coin.velocity = velocity
	coin.position = where
	coin.add_to_group("lair_things")
	game.arena.add_child(coin)
	return coin


func _nearest(me: Player, stands: Array, reach: float) -> int:
	var best := -1
	for i in stands.size():
		var away: Vector3 = me.global_position - stands[i].global_position
		if absf(away.y) < 2.0 and Vector2(away.x, away.z).length() < reach:
			reach = Vector2(away.x, away.z).length()
			best = i
	return best
