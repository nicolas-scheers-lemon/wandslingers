extends SceneTree
## Two real processes meet in the lair, play a whole match, come home together, part and meet again. Run one with "-- role=host", one with "-- role=join".
## Every spell goes through the real path: stroke -> recognition -> request -> server.

var game: Game
var role := "host"
var seen := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
	game = load("res://scenes/main.tscn").instantiate()
	if "steam" in OS.get_cmdline_user_args():  # with a stand-in for Steam
		game.steam = load("res://tests/fake_door.gd").new()
	root.add_child(game)
	_play()


func _play() -> void:
	await process_frame
	game.wand_pool = ["fire", "ice", "zap"]  # the script below goes looking for these
	var mine_first := "earth" if role == "host" else "shadow"
	var theirs_first := "shadow" if role == "host" else "earth"
	game.profile.loadout = [mine_first, ""] as Array[String]
	game.profile.outfit = Outfits.clean({"animal": "toad" if role == "host" else "raven", "hat": "crown" if role == "host" else "pumpkin"})
	if role == "host":
		Garden.ripe_at[7] = 0  # the guest should find it ripe too
		game.host()
	else:
		_go_there()
	var oops := await _meet_at_home()
	if oops != "":
		return _finish(oops)
	oops = await _travel("duel", 0)
	if oops != "":
		return _finish(oops)
	game.profile.coins = 0  # whatever fell out of that pot
	var me := game.local_player()
	var enemy := game.opponent_of(me.peer_id)
	# Each side brought one wand; both machines should know about both.
	if enemy.model.worn.hat != ("pumpkin" if role == "host" else "crown") or me.model.worn.hat != game.profile.outfit.hat:
		return _finish("wrong hats: %s and %s" % [me.model.worn, enemy.model.worn])
	if me.model.animal != ("toad" if role == "host" else "raven") or enemy.model.animal != ("raven" if role == "host" else "toad"):
		return _finish("wrong animals: %s and %s" % [me.model.animal, enemy.model.animal])
	if me.slots != [mine_first, ""] or enemy.slots != [theirs_first, ""]:
		return _finish("wrong wands: %s and %s" % [me.slots, enemy.slots])
	if role == "join":
		# Client: use each self spell, then attack once, then stand and lose.
		if not await _grab(me, "zap"):
			return _finish("could not pick up the zap wand")
		var before := me.global_position
		_draw(me, "blink")
		me.fire_at(Vector3.ZERO)
		if not await _until(func() -> bool: return me.global_position.distance_to(before) > 2.5, 2.0):
			return _finish("blink did not move me")
		# Find the moonstone and throw it at nobody.
		me.global_position = game.arena.prize_spot
		if not await _until(func() -> bool: return me.item == "moonstone", 2.0):
			return _finish("could not pick up the moonstone")
		me.use_item(Vector3(-15, 0, 3))
		if not await _until(func() -> bool: return me.item != "moonstone", 2.0):
			return _finish("the moonstone was not used up")
		# The host puts a tome there next, then boots. Read the one, hop with the other.
		if not await _until(func() -> bool: return me.item == "tome", 4.0):
			return _finish("could not pick up the tome")
		await create_timer(0.5).timeout  # items need a moment between uses
		me.use_item(Vector3.ZERO)
		if not await _until(func() -> bool: return me.tome_open, 2.0):
			return _finish("the tome stayed shut")
		for i in ItemRules.PAGES:
			_draw(me, me.tome_rune)
			if not await _until(func() -> bool: return me.tome_read == i + 1, 2.0):
				return _finish("page %d did not turn" % (i + 1))
		await create_timer(0.3).timeout
		me.use_item(Vector3(24, 0, 0))  # far from every wand, or it would drag the host in
		if not await _until(func() -> bool: return me.item == "", 2.0):
			return _finish("the tome was not used up")
		if not await _until(func() -> bool: return me.item == "boots", 4.0):
			return _finish("could not pick up the boots")
		me.jump()
		await create_timer(0.3).timeout
		me.jump()
		if not await _until(func() -> bool: return me.item_left == 3, 2.0) or me.velocity.y < 5.0:
			return _finish("the boots did not hop")
		for i in 5:  # quicker than the host can answer: three are left, so three it is
			me.jump()
		if me._hops_asked != 3 or not await _until(func() -> bool: return me.item == "", 2.0):
			return _finish("the boots did not wear out")
		await create_timer(0.5).timeout
		_draw(me, "shield")  # no click: defences go off when drawn
		if not await _until(func() -> bool: return me.shield > 0.0, 2.0):
			return _finish("shield never arrived from server")
		await create_timer(0.5).timeout
		if not await _grab(me, "ice"):
			return _finish("could not swap to the ice wand")
		_draw(me, "ice")
		me.fire_at(enemy.chest_position())
		if not await _until(func() -> bool: return enemy.health < 100.0, 3.0):
			return _finish("my ice shard did no damage")
	else:
		_lay_out(["tome", "boots"], enemy)
		await create_timer(1.5).timeout  # let the client check the wands we brought
		if not await _grab(me, "fire"):
			return _finish("could not pick up the fire wand")
		if not await _until(func() -> bool: return me.health < 100.0 and me.slow_time > 0.0, 25.0):
			return _finish("client's ice never hurt and slowed me")
		await create_timer(1.0).timeout  # let the client see the damage first
		_draw(me, "hotfoot")
		me.fire_at(Vector3.ZERO)
		if not await _until(func() -> bool: return me.hot_time > 0.0 and game.footprints.made > 0, 2.0):
			return _finish("hotfoot left no footprints")
		me.health = 100.0
		# Being shoved and swapped has to move the mage on the client's own machine.
		await create_timer(0.5).timeout  # cast cooldown
		var spot := enemy.global_position
		me.wand = "wind"
		me.mana = 100.0
		game.server_cast(1, "air_slash", enemy.chest_position(), 0.5)
		if not await _until(func() -> bool: return enemy.global_position.distance_to(spot) > 1.5, 3.0):
			return _finish("air slash did not move the client (from %s, me %s, now %s, mana %.0f, shield %.0f, item %s)" % [spot, me.global_position, enemy.global_position, me.mana, enemy.shield, enemy.item])
		await create_timer(1.5).timeout
		var mine := me.global_position
		me.wand = "shadow"
		me.mana = 100.0
		game.server_cast(1, "swap", Vector3.ZERO, 0.5)
		if not await _until(func() -> bool: return enemy.global_position.distance_to(mine) < 0.5, 3.0):
			return _finish("trade places did not move the client")
		me.wand = "fire"
		var attacks := ["fireball", "lightning", "spark", "ice"]
		var n := 0
		var limit := Time.get_ticks_msec() + 90000
		while not game.match_over:
			if Time.get_ticks_msec() > limit or not is_instance_valid(enemy):
				return _finish("match never ended")
			var spell: String = attacks[n % 4]
			if game.round_active and spell == "spark":
				n += 1  # only possible at the start of a round
			elif game.round_active and me.mana >= Spells.DATA[spell].mana and spell != "spark" and not await _grab(me, Wands.holding(spell)):
				n += 1  # the other mage has that wand
			elif game.round_active and me.mana >= Spells.DATA[spell].mana:
				var hp := enemy.health
				_draw(me, spell)
				me.fire_at(enemy.chest_position())
				await create_timer(1.2).timeout
				if enemy.health < hp or not game.round_active:
					seen[spell] = true
				n += 1
			await create_timer(0.1).timeout
		if not (seen.has("fireball") and seen.has("lightning")):
			return _finish("only these attacks landed: %s" % [seen.keys()])
	if not await _until(func() -> bool: return game.match_over, 90.0):
		return _finish("match never ended")
	if game.footprints.made == 0:
		return _finish("never saw a burning footprint")
	if game.scores[1] != 2:
		return _finish("wrong score %s" % game.scores)
	var pay := 2 * (2 * Game.ROUND_COINS + Game.WIN_COINS) if role == "host" else 2 * Game.LOSS_COINS
	if game.profile.coins != pay:
		return _finish("paid %d coins instead of %d" % [game.profile.coins, pay])
	print("[%s] final score %s" % [role, game.scores])
	# The client asks for a rematch, then leaves; the host must return to the menu.
	if role == "join":
		await create_timer(2.5).timeout  # the host script pauses after its last hit
		game._request_rematch.rpc_id(1)
	if not await _until(func() -> bool: return game.round_active and game.scores[1] == 0, 8.0):
		return _finish("rematch did not start (active %s, scores %s, players %d)" % [game.round_active, game.scores, game.players.size()])
	if role == "join":
		await create_timer(1.0).timeout  # give the host time to observe the new round
		game.leave()
	if not await _until(func() -> bool: return game.in_lair, 10.0):
		return _finish("going home did not take us both")
	await create_timer(0.8).timeout
	if not game.together() or _friend() == null or game.players.size() != 5:
		return _finish("not together at home any more")
	oops = await _travel("training", 1)
	if oops != "":
		return _finish(oops)
	if game.players.size() != 3 or not game.training or not game.players[Game.BOT_ID].is_bot:
		return _finish("no dummy to practise on together")
	await create_timer(0.5).timeout
	# The guest walks out in the middle, comes back, and then the host puts out the fire.
	if role == "join":
		game.part()
		if game.together() or not game.in_lair or game.local_player().peer_id != 1 or game.players.size() != 4:
			return _finish("parting did not take me to my own lair")
		await create_timer(1.5).timeout
		_go_there()
	elif not await _until(func() -> bool: return game.in_lair and not game.together() and game.is_hosting() and game.players.size() == 4, 10.0):
		return _finish("host did not notice the guest leaving")
	else:
		game.practice(2)  # passing the time; the guest's return ends it
	if not await _until(func() -> bool: return game.together() and game.in_lair and _friend() != null, 10.0):
		return _finish("could not meet again")
	await create_timer(1.0).timeout
	if role == "host":
		game.stop_hosting()
	if not await _until(func() -> bool: return not game.together() and game.in_lair and game.players.size() == 4 and game.local_player() != null, 10.0):
		return _finish("putting out the fire did not part us")
	await create_timer(1.0).timeout
	_finish("")


func _friend() -> Player:
	for p: Player in game.players.values():
		if not p.is_local and not p.is_bot:
			return p
	return null


## Both in the host's lair: seeing each other move, change clothes and wands, and slap.
func _meet_at_home() -> String:
	if not await _until(func() -> bool: return game.together() and game.in_lair and _friend() != null, 15.0):
		return "never met in the lair"
	await create_timer(0.5).timeout
	var me := game.local_player()
	var friend := _friend()
	if game.players.size() != 5 or (role == "join") != game.visiting():
		return "wrong company: %s" % [game.players.keys()]
	me.jump_to(Vector3(3, 0, 3) if role == "host" else Vector3(3, 0, 1.6))
	me.rotation.y = 0.0 if role == "host" else PI
	var there := Vector3(3, 0, 1.6) if role == "host" else Vector3(3, 0, 3)
	if not await _until(func() -> bool: return friend.global_position.distance_to(there) < 0.4, 3.0):
		return "do not see my friend move (%s)" % friend.global_position
	# New clothes and an empty rack
	game.profile.outfit = Outfits.clean({"animal": "toad" if role == "host" else "raven", "hat": "crown" if role == "host" else "pumpkin", "cape": Outfits.of_kind("cape")[0]})
	game.keeper._dress(me)
	if not await _until(func() -> bool: return friend.model.worn.cape == Outfits.of_kind("cape")[0], 3.0):
		return "do not see my friend's new cape"
	await create_timer(0.5).timeout
	if role == "join":
		me.slap()
		if not await _until(func() -> bool: return friend.health < 100.0, 2.0):
			return "my slap did not land"
	elif not await _until(func() -> bool: return me.health < 100.0, 4.0):
		return "was not slapped"
	await create_timer(1.0).timeout
	# Pots and dummies are shared
	if role == "join":
		var pots := get_nodes_in_group("pots").size()
		me.jump_to(Vector3(8.6, 0, 6.4))
		me.rotation.y = PI
		await create_timer(0.4).timeout
		me.slap()
		if not await _until(func() -> bool: return get_nodes_in_group("pots").size() < pots, 2.0):
			return "my slap broke no pot"
		game.ask_garden("pull", 0)
	# The guest pulled up the mandrake: it runs for both of us, along the same way
	if not await _until(func() -> bool: return game.keeper.garden._run >= 0.0, 4.0):
		return "no mandrake on the run"
	await create_timer(0.5).timeout
	if game.keeper.garden.grown(7) < 1.0 or game.keeper.garden.grown(5) >= 1.0:
		return "the garden is not the same: %s" % [Garden.ripe_at]
	if role == "host":
		game.ask_garden("pick", 3)
	if not await _until(func() -> bool: return game.keeper.garden.grown(3) < 1.0, 2.0):
		return "did not see the plant picked"
	return ""


## One of us alone in a portal goes nowhere; both together do.
func _travel(to: String, arena: int) -> String:
	var where := Vector3.ZERO
	for portal in Lair.PORTALS:
		if portal.to == to:
			where = portal.where
	var step := Vector3(0, 0, 3) if where.y > -1.0 else Vector3(0, 0, -3)
	game.local_player().jump_to(where + step)
	await create_timer(0.6).timeout
	if role == "join":
		await create_timer(1.5).timeout
		if not game.in_lair or not to in game.keeper.waiting.values():
			return "the host's portal did not wait for me (%s)" % game.keeper.waiting
	game.local_player().jump_to(where)
	if role == "host":
		await create_timer(0.7).timeout
		if not game.in_lair:
			return "left without my friend"
	if not await _until(func() -> bool: return game.round_active and not game.in_lair, 10.0):
		return "the portal %s did not take us (%s)" % [to, game.keeper.waiting]
	if game._arena_shown != arena or not game.together():
		return "not together in arena %d" % arena
	return ""


## Puts these where the moonstone was, each once the one before is used.
func _lay_out(items: Array, enemy: Player) -> void:
	for item: String in items:
		if not await _until(func() -> bool: return not is_instance_valid(enemy) or game.items.spots.is_empty() or (game.items.spots[-1].item == "" and enemy.item == ""), 15.0) or not is_instance_valid(enemy) or game.items.spots.is_empty():
			return
		game.items._put_out.rpc(game.items.spots.size() - 1, item, Items.uses(item))


## Goes to the stand with this wand and takes it the way a player would.
func _grab(me: Player, wand: String) -> bool:
	if wand in me.slots:
		me._ask_for_slot(me.slots.find(wand))
		return await _until(func() -> bool: return me.wand == wand, 1.0)
	for stand in game.stands:
		if stand.wand == wand:
			me.global_position = stand.global_position
			for attempt in 8:
				await create_timer(0.35).timeout
				if wand in me.slots:
					return await _grab(me, wand)
				Input.action_press("swap")
				await physics_frame
				await physics_frame
				Input.action_release("swap")
	return me.wand == wand


func _draw(me: Player, spell: String) -> void:
	me.stroke = PackedVector2Array()
	for p in Spells.shape_points(spell):
		me.stroke.append(p * 200.0)
	me.finish_stroke()


func _until(condition: Callable, seconds: float) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not condition.call():
		if Time.get_ticks_msec() > limit:
			return false
		await process_frame
	return true


func _finish(error: String) -> void:
	print("[%s] %s" % [role, "PASS" if error == "" else "FAIL: " + error])
	quit(0 if error == "" else 1)


func _go_there() -> void:
	if game.steam.on:
		game.visit(1)
	else:
		game.join("127.0.0.1")
