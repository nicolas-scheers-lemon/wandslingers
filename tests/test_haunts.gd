extends SceneTree
## The tavern, the observatory and the sea: walking there, the rules of every game, the owl's dare and the serpent.
## "-- part=walk", "-- part=play" or "-- part=sea" does a third of it.

var game: Game
var me: Player
var places: Dictionary
var failed := 0
var carried := ""  # by an owl nobody asked


func _initialize() -> void:
	create_timer(85.0).timeout.connect(quit.bind(2))
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7870 + ["", "walk", "play", "sea"].find(part)
	root.add_child(game)
	await create_timer(0.6).timeout
	me = game.local_player()
	me.set_physics_process(false)
	places = game.keeper.places
	_check("every place is there (%d)" % places.size(), places.size() == 10)
	if part in ["", "walk"]:
		await _ways()
	if part in ["", "play"]:
		_rules()
		await _tables()
	if part in ["", "sea"]:
		await _tower()
		await _sea()
	print("done, %d failed" % failed)
	quit(1 if failed else 0)


func _ways() -> void:
	me.is_local = false
	me.jump_to(LairTavern.TAVERN_WAY[0] + Vector3(0, 0.1, 0))
	_check("on foot to the tavern%s" % await _route(LairTavern.TAVERN_WAY + ([Vector3(-43.5, 0, -57), Vector3(-46.2, 0, -59.6)] as Array[Vector3])), LairTavern.in_tavern(me.global_position))
	for spot: Array in [["cards", TableCards.spot(0)], ["the pit", LairTavern.PIT + Vector3(-3.0, 0, 0.6)], ["the track", LairTavern.TRACK_FROM * Vector3(1, 0, 1) + Vector3(0, 0, -1.5)]]:
		me.jump_to(spot[1] + Vector3.UP * 0.1)
		await _still(20)
		_check("there is room at %s (%s)" % [spot[0], me.global_position.snapped(Vector3.ONE * 0.1)], LairPlace.flat(me.global_position, spot[1]) < 0.3 and absf(me.global_position.y) < 0.2)
	# Up the tower
	for side: float in [0.5, -0.5, 0.0]:  # in at the door, slowly, on either side of the middle
		me.jump_to(LairTower.TOWER + Vector3(side, 0.1, -7.0))
		for i in 200:
			me._move(Vector3(0, 0, 0.35), 1.0 / 60.0)
			await physics_frame
			_mind_owls()
		_check("in at the door, %.2f from the middle (%s)" % [side, me.global_position.snapped(Vector3.ONE * 0.1)], LairTower.in_tower(me.global_position))
	await _walk(LairTower.TOWER + Vector3(0, 0, -3.6))
	var way: Array[Vector3] = []
	for i in range(0, 25):
		var angle := LairTower.STAIR_FROM + TAU * LairTower.STAIR_TURNS * i / 24.0
		way.append(LairTower.TOWER + Vector3(sin(angle), 0, cos(angle)) * (LairTower.SHAFT - 0.75))
	var lost := await _route(way)
	_check("up the winding stair%s (%.1f high)" % [lost, me.global_position.y], absf(me.global_position.y - LairTower.LOFT) < 0.4)
	me.jump_to(LairTower.TOWER + Vector3(0, LairTower.LOFT + 0.1, 0) + Vector3(sin(2.95), 0, cos(2.95)) * 3.8)  # at the head of the stair
	var door := LairTower.TOWER + Vector3(sin(LairTower.BALCONY_DOOR), 0, cos(LairTower.BALCONY_DOOR)) * 6.0
	await _walk(door)
	_check("out on the balcony (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), LairPlace.flat(me.global_position, door) < 0.5 and absf(me.global_position.y - LairTower.LOFT) < 0.3)
	# Down to the sea
	me.jump_to(LairCliffs.CLIFF_WAY[0] + Vector3.UP * 0.2)
	_check("over the downs%s (%.1f high)" % [await _route(LairCliffs.CLIFF_WAY), me.global_position.y], absf(me.global_position.y - LairCliffs.TOP) < 0.6)
	_check("down the cliffs%s (%s)" % [await _route(LairCliffs.path_down()), me.global_position.snapped(Vector3.ONE * 0.1)], me.global_position.y < 0.5 and me.global_position.z < -104.0)
	_check("along the jetty%s" % await _route([Vector3(16, 0, -104.0), Vector3(16, 0, -110), Vector3(16, 0, -124)] as Array[Vector3]), absf(me.global_position.y - LairCliffs.JETTY.y) < 0.2)
	await _walk(Vector3(24, 0, -124))
	_check("and off it, if you like (%.1f)" % me.global_position.x, me.global_position.x > 17.5)
	# And back up, the quick way: straight up, and onto the cliff if you steer
	for steer: bool in [false, true]:
		me.jump_to(LairShore.BLOWHOLE + Vector3(0.3, 0.3, 0.2))
		me.rotation.y = PI
		me.is_local = true
		me.set_physics_process(true)
		var highest := 0.0
		var aside := 0.0
		for i in 260:
			await physics_frame
			highest = maxf(highest, me.global_position.y)
			aside = maxf(aside, LairPlace.flat(me.global_position, LairShore.BLOWHOLE + Vector3(0.3, 0, 0.2)))
			if steer and (me.global_position.y > LairCliffs.TOP or not me.is_physics_processing()):  # nobody holds the mouse here, so no keys
				me.set_physics_process(false)
				me._move(Vector3(0, 0, 1), 1.0 / 60.0)
			if steer and highest > LairCliffs.TOP and me.is_on_floor():
				break
		me.set_physics_process(false)
		me.is_local = false
		if steer:
			_check("steering in the air, you land on the cliff (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), absf(me.global_position.y - LairCliffs.TOP) < 0.4 and me.is_on_floor())
		else:
			_check("the blowhole throws you straight up (%.1f high, %.2f aside)" % [highest, aside], highest > LairCliffs.TOP + 1.5 and aside < 0.15)
		await create_timer(2.5).timeout
	me.jump_to(LairCliffs.HIDEOUT + Vector3(0, 0.2, 0))
	await _still(20)
	_check("the smugglers' cave has a floor (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), absf(me.global_position.y) < 0.4 and LairCliffs.in_hideout(me.global_position))
	_check("and no owl carried you off%s" % carried, carried == "")
	me.is_local = true


func _mind_owls() -> void:
	if me.holder != null and carried == "":
		carried = " (it did at %s)" % me.global_position.snapped(Vector3.ONE * 0.1)


func _rules() -> void:
	_check("aces count for what you need", TableCards.points([0, 12]) == 21 and TableCards.points([0, 13, 8]) == 21 and TableCards.points([9, 10, 11]) == 30)
	_check("21 in two cards pays more, a draw gives it back", TableCards.worth([0, 12], [9, 9], 10) == 25 and TableCards.worth([9, 8], [9, 8], 10) == 10 and TableCards.worth([9, 5, 9], [9, 5, 9], 10) == 0)
	_check("a bid must be higher", TableDice.beats([2, 1], [1, 6]) and TableDice.beats([1, 4], [1, 3]) and not TableDice.beats([1, 3], [1, 3]) and not TableDice.beats([1, 6], [2, 1]))
	var sane := true
	for i in 300:
		var own := [randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)]
		var bid := [randi_range(1, 9), randi_range(1, 6)]
		var says := TableDice.think(own, bid, 9, randf())
		sane = sane and (says.is_empty() or TableDice.beats(says, bid) and says[0] <= 9)
	_check("the regulars only say what they may", sane)
	# Over many nights the house wins a little, on whichever chicken
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var back := 0.0
	var longest := 0
	for i in 60:
		var hens := [{"breed": i % 6, "pluck": luck.randf_range(0.75, 1.25), "might": luck.randf_range(0.75, 1.25)}, {"breed": (i + 1 + i % 5) % 6, "pluck": luck.randf_range(0.75, 1.25), "might": luck.randf_range(0.75, 1.25)}]
		var odds := HenPit.odds(hens)
		for k in 40:
			var beats := HenPit.fight(hens, luck)
			back += odds[0] if beats.back().left[1] <= 0.0 else 0.0
			longest = maxi(longest, beats.size())
	_check("a coin on a chicken brings back %.2f" % (back / 2400.0), back / 2400.0 > 0.75 and back / 2400.0 < 1.0)
	_check("no fight lasts for ever (%d blows)" % longest, longest < 45)


func _tables() -> void:
	game.profile.coins = 100
	var cards: TableCards = places.cards
	me.jump_to(TableCards.spot(0) + Vector3.UP * 0.05)
	cards.visit(me, true, game.keeper.tag, "E")
	_check("you sit down at the cards", cards.seated and game.keeper.is_reading())
	cards.tap()
	cards.tap()
	_check("two taps are ten coins", game.profile.coins == 90 and cards.shown.hands[1].bet == 10)
	await create_timer(0.5).timeout
	cards.wave()
	for i in 80:
		if cards.shown.phase in ["play", "house"]:
			break
		await create_timer(0.05).timeout
	_check("he deals", cards.shown.hands[1].cards.size() == 2 and cards.shown.house.size() == 2)
	if cards.shown.phase == "play":
		cards.wave()
	var before := game.profile.coins
	var bet: int = 0
	for i in 80:
		cards._wait = minf(cards._wait, 0.05)
		if cards.shown.phase == "done":
			bet = TableCards.worth(cards.shown.hands[1].cards, cards._house, 10)
			break
		await create_timer(0.05).timeout
	await create_timer(0.1).timeout
	_check("and pays what it is worth (%d)" % bet, cards.shown.phase in ["done", "idle"] and game.profile.coins == before + bet)
	await create_timer(0.6).timeout
	game.profile.coins = 50
	cards.tap()
	await create_timer(0.1).timeout
	_check("and a tap starts the next one", cards.shown.phase == "bets" and cards.shown.hands[1].bet == 5 and cards._staked == 5 and game.profile.coins == 45)
	game.profile.coins = before + bet
	cards.stand_up()
	await create_timer(0.7).timeout
	_check("you get up again", not cards.seated and not game.keeper.is_reading())

	# The house stops when you have won enough
	var day := game.profile.luck
	game.profile.gamble(Profile.HOUSE - day)
	before = game.profile.coins
	_check("the purse is empty: no more bets today", game.profile.house_left() == 0 and not cards.stake(5) and game.profile.coins == before)
	game.profile.gamble(-Profile.HOUSE)

	var dice: TableDice = places.dice
	me.jump_to(LairTavern.DICE + Vector3(0, 0.05, 2.3))
	dice.visit(me, true, game.keeper.tag, "E")
	before = game.profile.coins
	dice.tap()
	dice._wait = 0.0
	await create_timer(0.3).timeout
	_check("two regulars join you, with three dice each", dice.seated and dice.shown.players.size() == 3 and dice.hidden.size() == 3 and game.profile.coins == before - 5)
	var rounds := 0
	for i in 700:
		if dice.shown.phase in ["over", "idle"]:
			break
		dice._ponder = 0.0
		if dice.shown.phase == "open":
			dice._wait = 0.0
		if dice._my_turn():
			if dice.shown.bid.is_empty() or dice.shown.bid[0] < 3:
				dice.tap()
			else:
				dice.wave()
				rounds += 1
		await physics_frame
	_check("until somebody has it all", dice.shown.phase in ["over", "idle"] and game.profile.coins in [before - 5, before + 10])
	dice.stand_up()
	await create_timer(0.7).timeout

	var pit: HenPit = places.pit
	game.profile.coins = 50
	me.jump_to(LairTavern.PIT + Vector3(-3.0, 0.05, 0))
	await create_timer(0.4).timeout
	pit.visit(me, true, game.keeper.tag, "E")
	_check("five on the left one", pit.shown.bets.get(1) == [0, 5] and game.profile.coins == 45)
	pit._wait = 0.0
	await create_timer(0.1).timeout
	var ends: float = pit._script.back().at
	Engine.time_scale = 4.0
	await create_timer(ends + 1.6).timeout
	Engine.time_scale = 1.0
	_check("the fight ends as it was written, and pays", pit.shown.phase == "after" and pit._hens[1 - pit._winner]._out and game.profile.coins == 45 + (int(5 * pit.shown.odds[0]) if pit._winner == 0 else 0))

	var snails: SnailRace = places.snails
	game.profile.coins = 50
	me.jump_to(LairTavern.MUGS[0] + Vector3(0, -LairTavern.MUGS[0].y + 0.05, 0))
	snails.asked(1, "bet", 2)
	snails._staked = 5
	snails._wait = 0.0
	await create_timer(0.1).timeout
	_check("they are off", snails.shown.phase == "run")
	snails.asked(1, "mug", null)
	_check("a drink from the bar", snails._mugs.has(1))
	snails.asked(1, "throw", 2)
	_check("thrown at one: it minds, one way or the other", not snails._mugs.has(1) and snails.shown.moods[2] != 0)
	Engine.time_scale = 6.0
	for i in 600:
		if snails.shown.phase == "after":
			break
		await physics_frame
	Engine.time_scale = 1.0
	_check("one of them gets there (%s)" % snails.shown.winner, snails.shown.phase == "after" and snails.shown.winner >= 0 and game.profile.coins == 50 + (18 if snails.shown.winner == 2 else 0))

	var sink: DishSink = places.sink
	before = game.profile.coins
	me.jump_to(LairTavern.SINK + Vector3(1.0, 0.05, 0.3))
	sink.visit(me, true, game.keeper.tag, "E")
	for i in 4000:
		sink.rub(Vector2(sin(i * 0.31), cos(i * 0.47)) * 60.0)
		if sink.washed > 0:
			break
	_check("a clean plate is two coins", sink.washed == 1 and game.profile.coins == before + DishSink.PER_PLATE)
	sink.stand_up()
	await create_timer(0.7).timeout


func _tower() -> void:
	var tower: Observatory = places.tower
	me.jump_to(LairTower.TOWER + Vector3(0, LairTower.LOFT + 0.05, 1.7))
	tower.visit(me, true, game.keeper.tag, "E")
	tower.aim = Observatory.seat_of(4) + Vector2(0.03, 0.02)
	await create_timer(0.2).timeout
	tower.tap()
	await create_timer(0.1).timeout
	_check("the world you stop at is where the portal goes", tower.at_world == 4 and game.arena_choice == 4)
	tower.stand_up()
	_check("and you are back in the dome", not tower.seated and me.camera.current)

	me.jump_to(LairTower.LETTER_PERCH + Vector3(0.9, 0.05, 0.5))
	var dare := Dares.today()
	var before := game.profile.coins
	_check("nothing for nothing", game.profile.dare_state(dare[1]) == "")
	Dares.did(game.profile, "something else")
	for i in dare[1]:
		_check("step %d of today's dare" % (i + 1), Dares.did(game.profile, dare[0]) == (i == dare[1] - 1))
	_check("once is enough", not Dares.did(game.profile, dare[0]) and game.profile.dare_state(dare[1]) == "done")
	tower.visit(me, true, game.keeper.tag, "E")
	tower.visit(me, true, game.keeper.tag, "E")
	_check("the owl pays, once", game.profile.coins == before + Dares.PAYS and game.profile.dare_state(dare[1]) == "paid")
	_check("the font has every letter of the post", (Dares.ALL.map(func(d: Array) -> String: return d[2]) + Fishing.LETTERS).all(func(s: String) -> bool: return RegEx.create_from_string("^[A-Za-z0-9 .,:;'!?()-]+$").search(s) != null))

	me.set_physics_process(true)
	me.jump_to(LairTower.RIDE_PERCH + Vector3(0.5, -1.2, 1.0))
	tower.ask("fly")
	await create_timer(2.0).timeout
	var high := me.global_position.y
	await create_timer(Observatory.FLIGHT - 1.2).timeout
	_check("the big owl takes you to the garden (%.1f high, then %s)" % [high, me.global_position.snapped(Vector3.ONE * 0.1)], high > 12.0 and me.holder == null and me.global_position.y < 0.6 and me.global_position.distance_to(Observatory.WAY_DOWN.back()) < 1.0)
	me.jump_to(Vector3(-22.6, 0.1, 1.0))
	await create_timer(0.3).timeout
	tower.visit(me, false, game.keeper.tag, "E")
	await create_timer(0.2).timeout
	var lifted := me.holder != null
	await create_timer(5.2).timeout
	_check("and fetches you from behind the tower", lifted and me.holder == null and me.global_position.z < -12.0)


func _sea() -> void:
	var fish: Fishing = places.jetty
	var tally := {}
	for i in 100:
		var got := Fishing.draw(i)
		tally[got] = tally.get(got, 0) + 1
	_check("mostly boots (%s)" % tally, tally.values().max() == tally.boot and tally.size() == Fishing.CATCH.size())
	me.jump_to(LairCliffs.JETTY + Vector3(0, 0.1, 0.8))
	fish.visit(me, true, game.keeper.tag, "E")
	fish.tap()
	await create_timer(0.7).timeout
	_check("a line in the water", fish._lines.has(1) and fish._bites[1][0] == "wait")
	fish._bites[1][1] = 0.0
	await create_timer(0.1).timeout
	_check("something bites", fish._bites[1][0] == "bite")
	fish.tap()
	await create_timer(0.1).timeout
	_check("and comes up", not fish._lines.has(1))
	await create_timer(1.0).timeout
	fish.seated = true
	fish.stand_up()
	await create_timer(0.7).timeout

	var sea: Seaside = places.sea
	me.set_physics_process(true)
	me.jump_to(Vector3(16.4, 0.6, -121.5))
	sea.ask("row")
	await create_timer(1.0).timeout
	_check("you sit in the boat", me.holder != null and me.global_position.distance_to(sea._boat.position) < 1.5)
	sea.afloat.going = Seaside.TRIP - 0.2
	await create_timer(0.6).timeout
	_check("and get out on the skerry (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.holder == null and Seaside.on_rock(me.global_position))
	sea._waiting = 9.0
	await create_timer(0.3).timeout
	_check("it comes", sea.up and sea.health == Seaside.HEALTH)
	await create_timer(1.8).timeout
	# Each of its three tricks hits whoever stands there, and misses whoever does not
	for trick: String in ["slam", "spit", "swell"]:
		for dodge: bool in [false, true]:
			sea._next_move = 99.0
			me.health = 100.0
			me.velocity = Vector3.ZERO
			me.jump_to(Seaside.ROCK + Vector3(0, 0.05, 0))
			_strike(sea, trick)
			sea._next_move = 99.0
			var left := 100.0
			for i in 260:
				if dodge and trick == "swell":
					me.global_position.y = Seaside.ROCK.y + 1.3
				elif dodge:
					me.global_position = Seaside.ROCK + _safe(sea, trick) + Vector3.UP * 0.05
				else:
					me.global_position = Seaside.ROCK + Vector3(0, 0.05, 0)
				me.velocity = Vector3.ZERO
				await physics_frame
				left = minf(left, me.health)
			_check("%s %s (%d left)" % [trick, "can be dodged" if dodge else "hurts", left], left == 100.0 if dodge else left < 95.0)
	me.health = 100.0
	var lying := sea.health
	game.keeper.server_struck(me.chest_position(), sea.serpent.heart(), 0.3, 1, "fireball")
	_check("fire hurts it", sea.health < lying)
	# From a real spell, not only on paper
	lying = sea.health
	me.mana = 100.0
	sea._go("sway")
	await create_timer(1.0).timeout
	me.jump_to(sea._foot() + (Seaside.ROCK - sea._foot()) * Vector3(1, 0, 1) * 0.7 + Vector3.UP * 1.9)
	game.server_shoot(1, "fireball", me.chest_position(), sea.serpent.heart(), 0.9)
	sea._next_move = 99.0
	await create_timer(1.2).timeout
	_check("also when you throw it (%d, then %d)" % [lying, sea.health], sea.health < lying)
	me.jump_to(Seaside.ROCK + Vector3.UP * 0.05)
	me.health = 5.0
	game._server_damage(me, 30.0)
	await create_timer(0.3).timeout
	_check("nobody dies: the sea takes you to the beach (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.global_position.distance_to(Seaside.ASHORE) < 4.0 and me.health == 100.0)
	await create_timer(2.8).timeout
	_check("it goes under when nobody is there, and the boat comes back", not sea.up and sea.afloat.going >= 0.0)
	sea.afloat.going = Seaside.TRIP
	me.jump_to(Seaside.ROCK + Vector3.UP * 0.05)
	await create_timer(1.8).timeout
	sea._go("gone")
	sea._waiting = 9.0
	await create_timer(0.3).timeout
	sea._go("sway")
	sea.health = 1.0
	sea._next_move = 99.0
	game.keeper.server_struck(me.chest_position(), sea.serpent.heart(), 0.3, 1, "fireball")
	await create_timer(0.2).timeout
	var coins := game.arena.get_children().filter(func(n: Node) -> bool: return n is Coin and n.global_position.z < -150.0).size()
	_check("beaten: %d coins on the rock" % coins, not sea.up and coins > 12)
	me.jump_to(Seaside.ROCK + Vector3(12.5, 0.0, 0))
	for i in 60:
		game.keeper.places.sea.visit(me, false, game.keeper.tag, "E")
		await physics_frame
	await create_timer(0.3).timeout
	_check("whoever falls in is washed ashore too (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.global_position.distance_to(Seaside.ASHORE) < 4.0)


func _strike(sea: Seaside, trick: String) -> void:
	for i in 200:
		game.climb.marks.clear(Seaside.PLACE_ID)
		sea._swells.map(func(s: Dictionary) -> void: s.node.queue_free())
		sea._swells.clear()
		sea._strike([me])
		if sea._last == trick:
			return


## Somewhere no mark is.
func _safe(sea: Seaside, trick: String) -> Vector3:
	for i in 80:
		var spot := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.9 * sqrt(i))
		if game.climb.marks._marks.all(func(m: Dictionary) -> bool: return m.age - m.wait < -0.3 or not FloorMarks.is_on(m, Seaside.ROCK + spot + Vector3.UP * 0.05)):
			return spot
	return Vector3.ZERO


## Which corner it got stuck at, if any.
func _route(points: Array[Vector3]) -> String:
	var stuck := ""
	for point in points:
		await _walk(point)
		if LairPlace.flat(me.global_position, point) > 0.6 and stuck == "":
			stuck = " (stuck at %s on the way to %s)" % [me.global_position.snapped(Vector3.ONE * 0.1), point.snapped(Vector3.ONE * 0.1)]
			break
	return stuck


func _walk(to: Vector3) -> void:
	for i in 420:
		var way := (to - me.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return
		me._move(way.normalized(), 1.0 / 60.0)
		await physics_frame
		_mind_owls()


func _still(frames: int) -> void:
	for i in frames:
		me._move(Vector3.ZERO, 1.0 / 60.0)
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += 0 if ok else 1
