class_name SnailRace
extends LairPlace
## Four snails in wizard hats. Put your coins beside the one you like. While they run you can take a drink from the bar
## and throw it: half of them wake a snail right up, and the other half put it to sleep.

const BET := 5
const MOST := 20
const PAYS := 3.6
const START_AFTER := 10.0
const PACE := 0.36
const DRINKS: Array[Color] = [Color(0.4, 1.0, 0.45), Color(1.0, 0.45, 0.75), Color(0.45, 0.75, 1.0), Color(1.0, 0.75, 0.25)]

## What everyone sees: phase, at (how far each is), moods, bets (who -> [snail, coins]), winner.
var shown := {"phase": "wait", "at": [0.0, 0.0, 0.0, 0.0], "moods": [0, 0, 0, 0], "bets": {}, "winner": -1}

var _wait := 0.0
var _next_word := 0.0
var _pace := [1.0, 1.0, 1.0, 1.0]
var _mood_for := [0.0, 0.0, 0.0, 0.0]
var _next_drink := 4.0
var _snails: Array[SnailLook] = []
var _staked := 0
var _mugs := {}  # who -> the drink in their hand
var _laid := Node3D.new()
var _strips: Array[MeshInstance3D] = []  # the lane of the snail you would get, and of the one you have
var _flags: Array[Node3D] = []
var _chosen := -1
var _chosen_at := 0


func _ready() -> void:
	place = "snails"
	position = LairTavern.TRACK_FROM
	for i in 4:
		var snail := SnailLook.new(i)
		snail.scale = Vector3.ONE * 1.75
		add_child(snail)
		_snails.append(snail)
		var skin := paint(SnailLook.COLORS[i], 1.0)
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_strips.append(part(self, box(), skin, Vector3(-LairTavern.TRACK_LONG / 2.0, 0.022, _lane(i)), Vector3.ZERO, Vector3(LairTavern.TRACK_LONG + 1.1, 0.012, LairTavern.LANE - 0.05)))
		var flag := Node3D.new()  # your colours on its back
		flag.position = Vector3(0.17, 0.12, 0)
		snail.add_child(flag)
		part(flag, cone(0.008, 0.008, 0.42, 5), paint(Color(0.5, 0.33, 0.18)), Vector3(0, 0.2, 0))
		part(flag, box(), paint(Color(0.96, 0.9, 0.7), 0.5), Vector3(0.12, 0.34, 0), Vector3.ZERO, Vector3(0.22, 0.15, 0.012))
		part(flag, cone(0.05, 0.05, 0.03, 9), paint(Color(1.0, 0.72, 0.2), 0.8), Vector3(0.12, 0.34, 0), Vector3(90, 0, 0))
		_flags.append(flag)
	add_child(_laid)
	for i in 8:  # what is on the bar, for throwing
		var spot: Vector3 = LairTavern.INN + Vector3(0.0, 1.16, 0) + Vector3(sin(0.62 + i * 0.1), 0, cos(0.62 + i * 0.1)) * (2.65 + 0.2 * (i % 2)) - position
		var mug := _mug(DRINKS[i % 4])
		mug.position = spot
		add_child(mug)
	super()


func _exit_tree() -> void:
	if _staked > 0:
		game.profile.earn(_staked)
		game.profile.gamble(_staked)


static func _mug(drink: Color) -> Node3D:
	var mug := Node3D.new()
	part(mug, cone(0.055, 0.05, 0.13, 8), paint(Color(0.5, 0.33, 0.18)), Vector3(0, 0.065, 0))
	part(mug, cone(0.047, 0.047, 0.01, 8), paint(drink, 1.2), Vector3(0, 0.128, 0))
	part(mug, box(), paint(Color(0.4, 0.4, 0.45)), Vector3(0.075, 0.07, 0), Vector3.ZERO, Vector3(0.03, 0.08, 0.02))
	return mug


func _lane(i: int) -> float:
	return (i - 1.5) * LairTavern.LANE


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	var at := me.global_position
	if not LairTavern.in_tavern(at):
		return
	if _mugs.has(me.peer_id):  # at whichever is most in front of you
		var best := _aim(me)
		if best >= 0:
			_choose(best)
			tag.hang(_snails[best].global_position + Vector3.UP * 0.95, key)
			if pressed:
				ask("throw", best)
		return
	if shown.phase == "wait":
		var start := position + Vector3(0.1, 0, -1.2)
		if flat(at, start) < 2.4 and at.z < position.z:
			var which := _looked_at(me)
			var mine: Array = shown.bets.get(me.peer_id, [])
			if not mine.is_empty():
				which = mine[0]
				if mine[1] >= MOST:
					return
			_choose(which)
			tag.hang(_snails[which].global_position + Vector3.UP * 0.95, key if game.profile.coins >= BET else "", BET)
			if pressed and _staked + BET <= MOST and stake(BET):
				_staked += BET
				ask("bet", which)
			return
	for spot in LairTavern.MUGS:
		if flat(at, spot) < 1.5:
			tag.hang(spot + Vector3.UP * 0.6, key)
			if pressed:
				ask("mug")
			return


func _choose(which: int) -> void:
	if which != _chosen:
		game.sounds.play("clunk", -18.0)
	_chosen = which
	_chosen_at = Time.get_ticks_msec()


## The lane you look at, or the nearest one to that.
func _looked_at(me: Player) -> int:
	var eye := me.camera.global_position
	var way := -me.camera.global_basis.z
	if way.y > -0.02:
		return 3 if position.z > eye.z else 0
	var spot := eye + way * ((position.y + 0.2 - eye.y) / way.y)
	return clampi(roundi((spot.z - position.z) / LairTavern.LANE + 1.5), 0, 3)


func _aim(me: Player) -> int:
	var best := -1
	var least := 0.5
	for i in 4:
		var to := _snails[i].global_position - me.camera.global_position
		var angle := (-me.camera.global_basis.z).angle_to(to)
		if to.length() < 11.0 and angle < least:
			least = angle
			best = i
	return best


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	match what:
		"state":
			tell("show", shown, who)
			for other: int in _mugs:
				tell("mug", other, who)
		"bet":
			var which: int = data if data is int else -1
			var before: Array = shown.bets.get(who, [which, 0])
			if shown.phase != "wait" or which < 0 or which > 3 or before[0] != which or before[1] >= MOST:
				tell("back", BET, who)
				return
			if (shown.bets as Dictionary).is_empty():
				_wait = START_AFTER if game.together() else 4.5
			shown.bets[who] = [which, before[1] + BET]
			tell("show", shown)
		"mug":
			if not _mugs.has(who):
				tell("mug", who)
		"throw":
			if _mugs.has(who) and data is int and data >= 0 and data < 4:
				_splash(data, who)


func _splash(which: int, who: int) -> void:
	var wakes := randf() < 0.5
	tell("thrown", {"who": who, "snail": which, "wakes": wakes, "drink": randi() % 4})
	if shown.phase == "run":
		shown.moods[which] = 1 if wakes else -1
		_mood_for[which] = 2.6 if wakes else 3.4


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	match shown.phase:
		"wait":
			_wait -= delta
			if _wait <= 0.0 and not (shown.bets as Dictionary).is_empty():
				shown.phase = "run"
				_next_drink = randf_range(3.0, 6.0)
				for i in 4:
					_pace[i] = randf_range(0.8, 1.2)
				tell("show", shown)
				tell("go")
		"run":
			_next_drink -= delta
			if _next_drink <= 0.0:  # the others in here have opinions too
				_next_drink = randf_range(4.5, 9.0)
				_splash(randi() % 4, 0)
			for i in 4:
				_mood_for[i] -= delta
				if _mood_for[i] <= 0.0:
					shown.moods[i] = 0
				_pace[i] = clampf(_pace[i] + randf_range(-1.0, 1.0) * delta * 1.6, 0.65, 1.4)
				shown.at[i] += delta * PACE * _pace[i] * [0.0, 1.0, 2.7][shown.moods[i] + 1]
				if shown.at[i] >= LairTavern.TRACK_LONG - 0.25 and shown.winner < 0:
					shown.winner = i
			_next_word -= delta
			if _next_word <= 0.0:
				_next_word = 0.2
				tell("run", [shown.at, shown.moods])
			if shown.winner >= 0:
				shown.phase = "after"
				_wait = 6.0
				tell("show", shown)
				tell("won", shown.winner)
				for who: int in shown.bets:
					var bet: Array = shown.bets[who]
					tell("pay", int(bet[1] * PAYS) if bet[0] == shown.winner else 0, who)
		"after":
			_wait -= delta
			if _wait <= 0.0:
				shown = {"phase": "wait", "at": [0.0, 0.0, 0.0, 0.0], "moods": [0, 0, 0, 0], "bets": {}, "winner": -1}
				tell("show", shown)
	for who: int in _mugs.keys():
		if not game.players.has(who):
			tell("empty", who)


# --- What it looks like ---

func happen(what: String, data: Variant) -> void:
	match what:
		"show":
			shown = data
			for old in _laid.get_children():
				old.free()
			for bet: Array in shown.bets.values():
				GameTable.coins(_laid, Vector3(0.52, 0.0, _lane(bet[0]) - 0.02), bet[1])
		"run":
			shown.at = data[0]
			shown.moods = data[1]
		"go":
			game.sounds.play_at("horn", position + Vector3(0, 1, 0), -8.0)
		"won":
			var where := _snails[data].global_position
			Effects.burst(game.effects, where + Vector3.UP * 0.4, SnailLook.COLORS[data], 1.2)
			game.sounds.play_at("cheer", where, -5.0)
		"pay":
			_staked = 0
			if data > 0:
				pay(data)
				game.did("snail")
				game.sounds.play("win", -9.0)
			else:
				game.sounds.play("fizzle", -7.0)
		"back":
			_staked = maxi(0, _staked - int(data))
			pay(data)
		"mug":
			if not _mugs.has(data):
				var mug := _mug(DRINKS[int(data) % 4])
				mug.scale = Vector3.ONE * 1.6
				add_child(mug)
				_mugs[data] = mug
				var holder: Player = game.players.get(data)
				if holder:
					game.sounds.play_at("clink", holder.chest_position(), -5.0)
		"empty":
			_drop(data)
		"thrown":
			_throw(data)


func _drop(who: int) -> void:
	if _mugs.has(who):
		_mugs[who].queue_free()
		_mugs.erase(who)


func _throw(data: Dictionary) -> void:
	var thrower: Player = game.players.get(data.who)
	var from := thrower.item_position() if thrower else LairTavern.MUGS[0] + Vector3(0.3, 0.6, 0.4)
	_drop(data.who)
	var mug := _mug(DRINKS[data.drink])
	mug.scale = Vector3.ONE * 1.5
	add_child(mug)
	mug.global_position = from
	game.sounds.play_at("throw", from, -6.0)
	var snail := _snails[data.snail]
	var to := snail.global_position + Vector3(-0.1 * maxf(0.0, signf(snail.pace)), 0.2, 0)
	var flight := mug.create_tween()
	flight.tween_method(func(part_: float) -> void:
		mug.global_position = from.lerp(to, part_) + Vector3.UP * sin(part_ * PI) * 1.1
		mug.rotation = Vector3(part_ * 9.0, 0, part_ * 5.0), 0.0, 1.0, 0.55)
	flight.tween_callback(func() -> void:
		mug.queue_free()
		Effects.burst(game.effects, to, DRINKS[data.drink], 0.55)
		game.sounds.play_at("plop", to, 0.0)
		game.sounds.play_at("critical" if data.wakes else "snore", to, -6.0 if data.wakes else 0.0))


func _process(delta: float) -> void:
	if Time.get_ticks_msec() - _chosen_at > 150:
		_chosen = -1
	var mine: Array = shown.bets.get(multiplayer.get_unique_id(), [-1, 0])
	for i in 4:
		var picked := i == _chosen
		_strips[i].visible = picked or i == mine[0]
		(_strips[i].material_override as StandardMaterial3D).albedo_color.a = 0.6 if picked and shown.phase == "wait" else 0.3
		_flags[i].visible = i == mine[0]
		var hop := absf(sin(Time.get_ticks_msec() / 160.0)) * 0.12 if picked and shown.phase == "wait" else 0.0
		_snails[i].scale = Vector3.ONE * lerpf(_snails[i].scale.x, 2.2 if picked else 1.75, minf(1.0, delta * 12.0))
		var x := lerpf(_snails[i].position.x, -float(shown.at[i]), minf(1.0, delta * 5.0))
		_snails[i].pace = absf(x - _snails[i].position.x) / maxf(delta, 0.001)
		_snails[i].position = Vector3(x, 0.02 + hop, _lane(i))
		_snails[i].mood = shown.moods[i]
	for who: int in _mugs:
		var holder: Player = game.players.get(who)
		if holder:
			_mugs[who].global_position = holder.item_position() + Vector3.DOWN * 0.1
			_mugs[who].global_rotation = Vector3(0, holder.rotation.y, 0)
