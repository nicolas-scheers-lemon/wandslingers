class_name HenPit
extends LairPlace
## Two chickens that know one spell each. They strut about first, so you can see who is big and who is quick; stand at
## the side of the one you like and put your coins on the edge. The slate says what five of them would become.

const BET := 5
const MOST := 20
const START_AFTER := 9.0
const BORED := 75.0  # new ones, if nobody wants to bet
const SIZE := LairTavern.PIT_SIZE - 0.35

## What everyone sees: phase, hens ([{breed, pluck, might}]), odds (what a coin becomes), bets (who -> [side, coins]).
var shown := {"phase": "strut", "hens": [], "odds": [2.0, 2.0], "bets": {}}

var _wait := 0.2
var _script := []  # what will happen in this fight, beat by beat; everyone gets it at once
var _beat := 0
var _clock := 0.0
var _hens: Array[HenLook] = []
var _goals: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _laid := Node3D.new()
var _slates: Array[Label3D] = []
var _staked := 0
var _next_cluck := 2.0
var _ring := MeshInstance3D.new()  # round the one you would get, and the one you have
var _chosen := -1
var _chosen_at := 0


func _ready() -> void:
	place = "pit"
	position = LairTavern.PIT + Vector3.UP * (LairTavern.PIT_FLOOR - 0.05)
	add_child(_laid)
	var hoop := TorusMesh.new()
	hoop.outer_radius = 0.5
	hoop.inner_radius = 0.42
	_ring.mesh = hoop
	_ring.material_override = paint(Color(1.0, 0.8, 0.35), 1.2)
	add_child(_ring)
	for side in 2:
		var board := Node3D.new()
		var x := -1.0 if side == 0 else 1.0
		board.position = Vector3(x * (LairTavern.PIT_SIZE - 0.02), 0.72, 0)
		board.rotation_degrees = Vector3(0, 90 * x, 4 * x)
		add_child(board)
		for back in 2:
			part(board, box(), paint(Color(0.34, 0.2, 0.12)), Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.42, 0.05))
			part(board, box(), paint(Color(0.06, 0.08, 0.08)), Vector3(0, 0, 0.028 * (1 - 2 * back)), Vector3.ZERO, Vector3(0.64, 0.34, 0.01))
			var words := WoodenTag.chalk(0.018)
			words.position.z = 0.04 * (1 - 2 * back)
			words.rotation.y = PI * back
			words.modulate = Color(0.95, 0.93, 0.8)
			board.add_child(words)
			_slates.append(words)
	super()


func _exit_tree() -> void:
	if _staked > 0:
		game.profile.earn(_staked)
		game.profile.gamble(_staked)


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	var away := flat(me.global_position, position)
	if away > 4.0 or shown.phase != "strut" or _hens.size() < 2:
		return
	var side := 0 if me.global_position.x < position.x else 1
	var mine: Array = shown.bets.get(me.peer_id, [])
	if not mine.is_empty() and (mine[0] != side or mine[1] >= MOST):
		return
	_chosen = side
	_chosen_at = Time.get_ticks_msec()
	tag.hang(_hens[side].global_position + Vector3.UP * 1.45, key if game.profile.coins >= BET else "", BET)
	if pressed and _staked + BET <= MOST and stake(BET):
		_staked += BET
		ask("bet", side)


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	if what == "state":
		tell("show", shown, who)
	elif what == "bet":
		var side: int = data if data is int else -1
		var before: Array = shown.bets.get(who, [side, 0])
		if shown.phase != "strut" or not side in [0, 1] or before[0] != side or before[1] >= MOST:
			tell("back", BET, who)
			return
		if (shown.bets as Dictionary).is_empty():
			_wait = START_AFTER if game.together() else 4.0
		shown.bets[who] = [side, before[1] + BET]
		tell("show", shown)


func _new_pair() -> void:
	var kinds := range(HenLook.BREEDS.size())
	kinds.shuffle()
	var hens := []
	for i in 2:
		hens.append({"breed": kinds[i], "pluck": randf_range(0.75, 1.25), "might": randf_range(0.75, 1.25)})
	shown = {"phase": "strut", "hens": hens, "odds": odds(hens), "bets": {}}
	_wait = BORED
	tell("show", shown)


## What a coin on either becomes: a tenth of it stays with the house.
static func odds(hens: Array) -> Array:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var won := 0
	for i in 300:
		if fight(hens, luck).back().left[1] <= 0.0:
			won += 1
	var chance := clampf(won / 300.0, 0.12, 0.88)
	return [snappedf(0.92 / chance, 0.1), snappedf(0.92 / (1.0 - chance), 0.1)]


## Beat by beat: who does what, whether it hits, and how much each has left.
static func fight(hens: Array, luck: RandomNumberGenerator) -> Array:
	var out := []
	var left := [100.0 * hens[0].pluck, 100.0 * hens[1].pluck]
	var at := 1.2
	var by := luck.randi() % 2
	var gone := [false, false]  # just blinked away, so nothing hits it
	while left[0] > 0.0 and left[1] > 0.0:
		var spell: String = HenLook.BREEDS[hens[by].breed].spell
		var them := 1 - by
		var might: float = hens[by].might
		var hit: bool = luck.randf() < 0.76 and not gone[them]
		gone[them] = false
		var harm := luck.randf_range(12.0, 24.0) * might
		var next := them
		match spell:
			"boulder": harm = luck.randf_range(20.0, 34.0) * might if luck.randf() < 0.72 else 0.0
			"lightning": harm = luck.randf_range(6.0, 34.0) * might
			"ice":
				harm *= 0.72
				if hit and luck.randf() < 0.42:
					next = by  # the other is a block of ice for a moment
			"blink":
				harm *= 0.95
				gone[by] = luck.randf() < 0.4
			"whirlwind": harm *= 1.02
			"fireball": harm *= 1.04
		hit = hit and harm > 0.0
		if hit:
			left[them] = maxf(0.0, left[them] - harm)
		if left[them] <= 0.0:
			next = by
		out.append({"at": at, "by": by, "hit": hit, "froze": spell == "ice" and next == by and left[them] > 0.0, "gone": gone[by], "left": left.duplicate(), "turn": luck.randf() * TAU})
		at += luck.randf_range(0.95, 1.5)
		by = next
	return out


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	match shown.phase:
		"strut":
			if (shown.bets as Dictionary).is_empty():
				_new_pair()
				return
			var luck := RandomNumberGenerator.new()
			luck.randomize()
			var beats := fight(shown.hens, luck)
			shown.phase = "fight"
			_wait = beats.back().at + 1.0
			tell("show", shown)
			tell("fight", beats)
		"fight":
			shown.phase = "after"
			var winner := _winner
			for who: int in shown.bets:
				var bet: Array = shown.bets[who]
				tell("pay", int(bet[1] * shown.odds[winner]) if bet[0] == winner else 0, who)
			_wait = 5.0
			tell("show", shown)
		"after":
			_new_pair()


var _winner := 0


# --- What it looks like ---

func happen(what: String, data: Variant) -> void:
	match what:
		"show":
			shown = data
			_dress()
		"fight":
			_script = data
			_beat = 0
			_clock = 0.0
			_winner = 0 if _script.back().left[1] <= 0.0 else 1
			game.sounds.play_at("gong", position + Vector3.UP, -8.0)
			_goals = [Vector3(-1.1, 0, 0.2), Vector3(1.1, 0, -0.2)]
		"back":
			_staked = maxi(0, _staked - int(data))
			pay(data)
		"pay":
			_staked = 0
			if data > 0:
				pay(data)
				game.sounds.play("win", -9.0)
			else:
				game.sounds.play("fizzle", -7.0)


func _dress() -> void:
	var same: bool = _hens.size() == 2 and (shown.hens as Array).size() == 2 and _hens[0].breed == shown.hens[0].breed and _hens[1].breed == shown.hens[1].breed
	if shown.phase == "strut" and (not same or _script.size() > 0) and (shown.bets as Dictionary).is_empty() or _hens.is_empty():
		_script = []
		for hen in _hens:
			hen.queue_free()
		_hens.clear()
		for i in (shown.hens as Array).size():
			var hen := HenLook.new(shown.hens[i].breed, 1.2 + 0.9 * (shown.hens[i].pluck - 0.75))
			hen.position = Vector3(-1.2 + 2.4 * i, 0.05, 0)
			add_child(hen)
			_hens.append(hen)
			Effects.dust(game.effects, hen.global_position, Vector3.ZERO)
	for i in 4:
		_slates[i].text = "%d: %d" % [BET, int(BET * shown.odds[i / 2])]
	for old in _laid.get_children():
		old.free()
	var piles := [0, 0]
	for bet: Array in shown.bets.values():
		piles[bet[0]] += bet[1]
	for side in 2:
		GameTable.coins(_laid, Vector3((LairTavern.PIT_SIZE + 0.1) * (-1 if side == 0 else 1), 0.43, 0.62), mini(piles[side], 40))


func _process(delta: float) -> void:
	_ring.hide()
	if _hens.size() < 2:
		return
	var mine: int = shown.bets.get(multiplayer.get_unique_id(), [-1, 0])[0]
	if mine < 0 and Time.get_ticks_msec() - _chosen_at < 150:
		mine = _chosen
	if mine >= 0:
		_ring.show()
		_ring.position = _hens[mine].position * Vector3(1, 0, 1) + Vector3.UP * 0.08
	_next_cluck -= delta
	if _next_cluck < 0.0:
		_next_cluck = randf_range(1.5, 5.0)
		game.sounds.play_at("cluck", position + Vector3.UP * 0.5, -9.0)
	if not _script.is_empty() and _beat <= _script.size():
		_clock += delta
		if _beat < _script.size() and _clock >= _script[_beat].at:
			_play(_script[_beat])
			_beat += 1
	for i in 2:
		var hen := _hens[i]
		if hen._out or hen._frozen > 0.0:
			hen.speed = 0.0
			continue
		var pace: float = 0.45 + 1.1 * (shown.hens[i].might - 0.75) * 2.0
		if _script.is_empty():  # round and round on its own side
			if flat(hen.position, _goals[i]) < 0.15 or _goals[i] == Vector3.ZERO:
				var turn_ := randf() * TAU
				_goals[i] = Vector3((-1.0 if i == 0 else 1.0) * (1.05 + 0.75 * cos(turn_)), 0.05, 1.35 * sin(turn_))
		else:
			pace = 1.9
		var way := (_goals[i] - hen.position) * Vector3(1, 0, 1)
		var step := way.limit_length(pace * delta)
		hen.position += step
		hen.speed = step.length() / maxf(delta, 0.001)
		var look := way if _script.is_empty() and way.length() > 0.1 else (_hens[1 - i].position - hen.position) * Vector3(1, 0, 1)
		if look.length() > 0.1:
			hen.rotation.y = lerp_angle(hen.rotation.y, atan2(-look.x, -look.z), minf(1.0, delta * 7.0))


func _play(beat: Dictionary) -> void:
	var me := _hens[beat.by]
	var them := _hens[1 - int(beat.by)]
	var spell: String = HenLook.BREEDS[me.breed].spell
	var color: Color = HenLook.BREEDS[me.breed].tail
	var from := me.global_position + Vector3.UP * 0.55
	var to := them.global_position + Vector3.UP * (0.4 if beat.hit else 0.1) + (Vector3.ZERO if beat.hit else Vector3(sin(beat.turn), 0, cos(beat.turn)) * 0.8)
	me.cast()
	game.sounds.play_at("cluck", from, -3.0)
	match spell:
		"lightning":
			Effects.bolt(game.effects, from, to, Spells.DATA.lightning.color)
		"whirlwind":
			Effects.shockwave(game.effects, me.global_position, color, 1.3)
			me.create_tween().tween_property(me, "rotation:y", me.rotation.y + TAU * 2.0, 0.5)
		_:
			_throw(from, to, color, 0.2 if spell == "boulder" else 0.13)
	var hen := them
	await get_tree().create_timer(0.24).timeout
	if not is_instance_valid(hen) or not is_inside_tree():
		return
	SpellLooks.impact(game.effects, to, "soul_drain" if spell == "blink" else "air_slash" if spell == "whirlwind" else spell, 0.32)
	game.sounds.play_at({"fireball": "hit_fireball", "ice": "hit_ice", "lightning": "lightning", "boulder": "hit_boulder", "whirlwind": "hit_air_slash", "blink": "blink"}[spell], to, -9.0)
	if beat.hit:
		hen.hurt()
		game.sounds.play_at("squawk", to, -5.0)
		for i in 5:  # feathers
			_feather(to, HenLook.BREEDS[hen.breed].color)
	if beat.froze:
		hen.freeze(1.5)
	if beat.gone and is_instance_valid(me):  # it did not mean to do that
		Effects.burst(game.effects, me.global_position + Vector3.UP * 0.4, color, 0.6)
		me.position = Vector3(cos(beat.turn) * 1.3, 0.05, sin(beat.turn) * 1.3)
		Effects.burst(game.effects, me.global_position + Vector3.UP * 0.4, color, 0.6)
	_goals[beat.by] = Vector3(cos(beat.turn + 1.0) * 1.2, 0.05, sin(beat.turn + 1.0) * 1.2)
	_goals[1 - int(beat.by)] = -_goals[beat.by] * 0.9
	if beat.left[1 - int(beat.by)] <= 0.0 and is_instance_valid(hen):
		hen.faint()
		if is_instance_valid(me):
			me.crow()
		game.sounds.play_at("rooster", position + Vector3.UP, -6.0)
		game.sounds.play_at("cheer", position + Vector3.UP, -9.0)


func _throw(from: Vector3, to: Vector3, color: Color, size: float) -> void:
	var bolt := part(game.effects, ball(7), paint(color, 2.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size)
	bolt.global_position = from
	var flight := bolt.create_tween()
	flight.tween_property(bolt, "global_position", to, 0.24)
	flight.tween_callback(bolt.queue_free)


func _feather(from: Vector3, color: Color) -> void:
	var one := part(game.effects, box(), paint(color.lightened(0.2)), Vector3.ZERO, Vector3(randf() * 90, randf() * 360, 0), Vector3(0.03, 0.01, 0.13))
	one.global_position = from
	var fall := one.create_tween()
	fall.tween_property(one, "global_position", from + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.6), randf_range(-0.6, 0.6)), 0.25).set_ease(Tween.EASE_OUT)
	fall.tween_property(one, "global_position", Vector3(from.x + randf_range(-0.9, 0.9), position.y + 0.08, from.z + randf_range(-0.9, 0.9)), 1.4)
	fall.parallel().tween_property(one, "rotation:y", randf() * 9.0, 1.4)
	fall.tween_interval(1.5)
	fall.tween_callback(one.queue_free)
