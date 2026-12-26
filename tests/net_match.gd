extends SceneTree
## Plays a whole match between two real processes. Run one with "-- role=host", one with "-- role=join".
## Every spell goes through the real path: stroke -> recognition -> request -> server.

var game: Game
var role := "host"
var seen := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_play()


func _play() -> void:
	await process_frame
	game.wand_pool = ["fire", "ice", "zap"]  # the script below goes looking for these
	var mine_first := "earth" if role == "host" else "shadow"
	var theirs_first := "shadow" if role == "host" else "earth"
	game.profile.loadout = [mine_first, ""] as Array[String]
	game.profile.outfit = Outfits.clean({"hat": "crown" if role == "host" else "pumpkin"})
	if role == "host":
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.round_active and not game.in_lair, 15.0):
		return _finish("round never started")
	var me := game.local_player()
	var enemy := game.opponent_of(me.peer_id)
	# Each side brought one wand; both machines should know about both.
	if enemy.model.worn.hat != ("pumpkin" if role == "host" else "crown") or me.model.worn.hat != game.profile.outfit.hat:
		return _finish("wrong hats: %s and %s" % [me.model.worn, enemy.model.worn])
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
		if not await _until(func() -> bool: return me.item == "" and game.items.spots[-1].item == "", 2.0):
			return _finish("the moonstone was not used up")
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
		await create_timer(1.5).timeout  # let the client check the wands we brought
		if not await _grab(me, "fire"):
			return _finish("could not pick up the fire wand")
		if not await _until(func() -> bool: return me.health < 100.0 and me.slow_time > 0.0, 12.0):
			return _finish("client's ice never hurt and slowed me")
		await create_timer(1.0).timeout  # let the client see the damage first
		_draw(me, "heal")
		me.fire_at(Vector3.ZERO)
		if not await _until(func() -> bool: return me.health >= 100.0, 2.0):
			return _finish("heal did not work")
		# Being shoved and swapped has to move the mage on the client's own machine.
		await create_timer(0.5).timeout  # cast cooldown
		var spot := enemy.global_position
		me.wand = "wind"
		me.mana = 100.0
		game.server_cast(1, "air_slash", enemy.chest_position(), 0.5)
		if not await _until(func() -> bool: return enemy.global_position.distance_to(spot) > 1.5, 3.0):
			return _finish("air slash did not move the client")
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
	if game.scores[1] != 3:
		return _finish("wrong score %s" % game.scores)
	var pay := 2 * (3 * Game.ROUND_COINS + Game.WIN_COINS) if role == "host" else 2 * Game.LOSS_COINS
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
		game.leave("")
	elif not await _until(func() -> bool: return game.in_lair, 10.0):
		return _finish("host did not notice the client leaving")
	# Meet again, and this time the host walks out.
	if role == "host":
		game.choose_arena(1)  # the guest should follow into this arena
		game.host()
	else:
		await create_timer(1.0).timeout
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.round_active and not game.in_lair, 10.0):
		return _finish("second match did not start")
	if game._arena_shown != 1 or absf(absf(game.local_player().global_position.z) - 15.0) > 0.5:
		return _finish("not in the host's arena")
	if role == "host":
		await create_timer(1.0).timeout
		game.leave("")
	elif not await _until(func() -> bool: return game.in_lair, 10.0):
		return _finish("client did not notice the host leaving")
	elif game._arena_shown != Game.LAIR or game.local_player() == null:
		return _finish("client did not get home")
	await create_timer(1.0).timeout
	_finish("")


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
