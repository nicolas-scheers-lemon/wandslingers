class_name TableDice
extends GameTable
## Liar's dice. Everyone hides three dice under a cup, and says how many of one number there are under all of them
## together; the next one says more, or calls it a lie. Whoever is wrong loses a die, and the last with any takes the pot.
## The walking keys turn the dice you are about to say, a tap says it, a wave of your wand calls the lie.
## Two regulars sit in when there are not enough of you.

const ANTE := 5
const START_AFTER := 6.0
const THINK := 40.0
const TOP := 0.985
const DICE_EACH := 3
const PLACES: Array[float] = [0.0, 0.9, 2.2, -2.2, -0.9]  # 2 and 3 belong to the regulars
const MINE: Array[int] = [0, 1, 4, 2, 3]  # in which order you fill them
const DIE := 0.15

## What everyone sees: phase, players (in turn: {who, seat, left}), at (whose turn), bid ([how many, of what, by whom]),
## pot, and open: seat -> dice, when the cups are up.
var shown := {"phase": "idle", "players": [], "at": 0, "bid": [], "pot": 0, "open": {}, "loser": 0}
var hidden: Array = []  # what is under your own cup

var _under := {}  # host only: who -> dice
var _wait := 0.0
var _ponder := 0.0
var _laid := Node3D.new()
var _saying := [1, 2]  # what you are about to say
var _paid := 0
var _heard := []  # the last thing somebody said
var _seat := 0
var _cups := {}  # seat -> cup
var _regulars := {}  # seat -> model
var _time := 0.0


func _ready() -> void:
	place = "dice"
	position = LairTavern.DICE
	super()
	add_child(_laid)
	slate(Vector3(0, TOP, -0.72), 0.0, "tap: say it\nwave: liar!")
	for who: Array in [[2, 4, {"animal": "wolf", "hat": "", "extra": "scarf"}], [3, 2, {"animal": "goat", "hat": "wide_brim"}]]:
		var guest := MageModel.new()
		guest.build(who[1], Outfits.clean(who[2]))
		var out := _out(who[0])
		guest.position = out * 1.95
		guest.rotation.y = PLACES[who[0]]
		add_child(guest)
		_regulars[who[0]] = guest
	for seat in PLACES.size():
		var cup := Node3D.new()
		cup.position = _cup_spot(seat)
		add_child(cup)
		part(cup, cone(0.13, 0.19, 0.3, 10), paint([Color(0.45, 0.25, 0.14), Color(0.3, 0.32, 0.4), Color(0.5, 0.2, 0.16), Color(0.24, 0.36, 0.24), Color(0.42, 0.34, 0.18)][seat]), Vector3(0, 0.15, 0))
		for y: float in [0.05, 0.25]:
			part(cup, cone(0.185 if y < 0.1 else 0.15, 0.19 if y < 0.1 else 0.155, 0.03, 10), paint(Color(0.68, 0.5, 0.24)), Vector3(0, y, 0))
		_cups[seat] = cup


func _exit_tree() -> void:
	super()
	if _paid > 0:
		game.profile.earn(_paid)
		game.profile.gamble(_paid)


static func _out(seat: int) -> Vector3:
	return Vector3(sin(PLACES[seat]), 0, cos(PLACES[seat]))


static func _cup_spot(seat: int) -> Vector3:
	return _out(seat) * 0.98 + Vector3.UP * TOP


func _mine() -> Dictionary:
	for one: Dictionary in shown.players:
		if one.who == multiplayer.get_unique_id():
			return one
	return {}


func _my_turn() -> bool:
	return shown.phase == "bid" and not (shown.players as Array).is_empty() and shown.players[shown.at].who == multiplayer.get_unique_id()


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	if flat(me.global_position, position) > 2.6:
		return
	tag.hang(position + Vector3.UP * 1.75, key)
	if not pressed:
		return
	var taken: Array = [2, 3]
	for one: Dictionary in shown.players:
		if one.who != me.peer_id:
			taken.append(one.seat)
	_seat = _mine().seat if not _mine().is_empty() else seat_for(me, range(PLACES.size()).map(func(s: int) -> Vector3: return position + _out(s) * 2.0), taken)
	if _seat < 0:
		return
	me.jump_to(position + _out(_seat) * 2.0)
	me.rotation.y = PLACES[_seat]
	sit(position + _out(_seat) * 1.75 + Vector3.UP * 2.35, position + Vector3.UP * 0.95 + _out(_seat) * 0.18)
	_lay()


func tap() -> void:
	if shown.phase in ["idle", "ante"]:
		if _paid == 0 and stake(ANTE):
			_paid = ANTE
			ask("ante", _seat)
	elif _my_turn() and beats(_saying, shown.bid):
		ask("say", _saying)


func wave() -> void:
	if _my_turn() and not (shown.bid as Array).is_empty():
		game.sounds.play("throw", -10.0)
		ask("liar")


func turn(way: Vector2i) -> void:
	if not _my_turn():
		return
	_saying = [clampi(_saying[0] + way.y, 1, _all_dice()), posmod(_saying[1] - 1 + way.x, 6) + 1]
	if not beats(_saying, shown.bid):  # there is no going down
		if way.y < 0 or way.x == 0:
			_saying = [clampi(shown.bid[0] + (1 if _saying[1] <= shown.bid[1] else 0), 1, _all_dice()), _saying[1]]
		else:
			_saying[0] = mini(shown.bid[0] + (1 if _saying[1] <= shown.bid[1] else 0), _all_dice())
	game.sounds.play("clunk", -16.0)
	_lay()


func _all_dice() -> int:
	return (shown.players as Array).reduce(func(sum: int, one: Dictionary) -> int: return sum + one.left, 0)


static func beats(say: Array, bid: Array) -> bool:
	return bid.is_empty() or say[0] > bid[0] or say[0] == bid[0] and say[1] > bid[1]


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	var all: Array = shown.players
	match what:
		"state":
			tell("show", shown, who)
			if _under.has(who):
				tell("yours", _under[who], who)
		"ante":
			var seat: int = data if data is int else -1
			var free: bool = seat in [0, 1, 4] and not all.any(func(p: Dictionary) -> bool: return p.seat == seat or p.who == who)
			if not shown.phase in ["idle", "ante"] or not free:
				tell("back", ANTE, who)
				return
			all.append({"who": who, "seat": seat, "left": DICE_EACH})
			shown.phase = "ante"
			shown.pot = all.size() * ANTE
			_wait = START_AFTER if game.together() else 1.5
			tell("show", shown)
		"say":
			if _turn_of(who) and data is Array and data.size() == 2 and data[0] is int and data[1] is int \
					and data[0] >= 1 and data[0] <= _all_dice() and data[1] >= 1 and data[1] <= 6 and beats(data, shown.bid):
				_say(data)
		"liar":
			if _turn_of(who) and not (shown.bid as Array).is_empty():
				_liar()


func _turn_of(who: int) -> bool:
	return shown.phase == "bid" and shown.players[shown.at].who == who


func _say(bid: Array) -> void:
	shown.bid = [bid[0], bid[1], shown.players[shown.at].seat]
	shown.at = (shown.at + 1) % (shown.players as Array).size()
	_next_turn()
	tell("show", shown)


func _next_turn() -> void:
	_wait = THINK
	_ponder = randf_range(1.6, 3.4)


func _roll() -> void:
	shown.phase = "bid"
	shown.bid = []
	shown.open = {}
	_under.clear()
	for one: Dictionary in shown.players:
		var dice := []
		for i in one.left:
			dice.append(randi_range(1, 6))
		dice.sort()
		_under[one.who] = dice
		if one.who > 0:
			tell("yours", dice, one.who)
	_next_turn()
	tell("show", shown)
	tell("rolled")


static func count(dice: Dictionary, face: int) -> int:
	var sum := 0
	for some: Array in dice.values():
		sum += some.count(face)
	return sum


func _liar() -> void:
	var all: Array = shown.players
	var caller: int = shown.at
	var liar := 0
	for i in all.size():
		if all[i].seat == shown.bid[2]:
			liar = i
	var true_: bool = count(_under, shown.bid[1]) >= shown.bid[0]
	var loser: int = caller if true_ else liar
	shown.phase = "open"
	shown.open = {}
	for one: Dictionary in all:
		shown.open[one.seat] = _under[one.who]
	shown.loser = all[loser].seat
	shown.at = loser
	_wait = 5.0
	tell("show", shown)
	tell("lifted", {"caller": all[caller].seat, "right": not true_})


func _after_open() -> void:
	var all: Array = shown.players
	all[shown.at].left -= 1
	if all[shown.at].left <= 0:
		all.remove_at(shown.at)
		shown.at = shown.at % maxi(1, all.size())
	if all.size() <= 1 or all.all(func(p: Dictionary) -> bool: return p.who < 0):
		var winner: Dictionary = all[0]
		if winner.who > 0:
			tell("won", shown.pot, winner.who)
		shown.phase = "over"
		shown.open = {}
		shown.players = [winner]
		_wait = 3.5
		tell("over", winner.seat)
		tell("show", shown)
	else:
		_roll()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or shown.phase == "idle":
		return
	var all: Array = shown.players
	for one: Dictionary in all.duplicate():  # somebody went home, and left their dice
		if one.who > 0 and not game.players.has(one.who):
			var was := all.find(one)
			all.erase(one)
			if was < shown.at:
				shown.at -= 1
			if shown.phase == "bid":
				if not all.is_empty():
					shown.at = shown.at % all.size()
				shown.bid = []
				tell("show", shown)
	if not all.any(func(p: Dictionary) -> bool: return p.who > 0) and shown.phase != "over":
		_clear()
		return
	_wait -= delta
	match shown.phase:
		"ante":
			if _wait <= 0.0:
				for extra: int in [2, 3]:
					if all.size() < 3:
						all.append({"who": -extra, "seat": extra, "left": DICE_EACH})
				all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return PLACES[a.seat] < PLACES[b.seat])
				shown.pot = all.size() * ANTE
				shown.at = randi() % all.size()
				_roll()
		"bid":
			var who: int = all[shown.at].who
			_ponder -= delta
			if who < 0 and _ponder <= 0.0:
				var idea := think(_under[who], shown.bid, _all_dice(), randf())
				if idea.is_empty():
					_liar()
				else:
					_say(idea)
			elif _wait <= 0.0:
				if (shown.bid as Array).is_empty() or shown.bid[0] == 1:
					var low := [1, 1] if (shown.bid as Array).is_empty() else [2, 1]
					_say(low)
				else:
					_liar()
		"open":
			if _wait <= 0.0:
				_after_open()
		"over":
			if _wait <= 0.0:
				_clear()


func _clear() -> void:
	shown = {"phase": "idle", "players": [], "at": 0, "bid": [], "pot": 0, "open": {}, "loser": 0}
	_under.clear()
	tell("show", shown)


## What a regular says to that, or nothing: that is a lie. They count on the others for a sixth of their dice, and
## now and then they make something up.
static func think(own: Array, bid: Array, all: int, luck: float) -> Array:
	if not bid.is_empty():
		var need: int = bid[0] - own.count(bid[1])
		var chance := _at_least(need, all - own.size())
		if chance < 0.3 + 0.12 * luck or bid[0] >= all and bid[1] == 6:
			return []
	var best := []
	var hope := -1.0
	for face in range(1, 7):
		var many := 1
		while not beats([many, face], bid):
			many += 1
		if many > all:
			continue
		var chance := _at_least(many - own.count(face), all - own.size()) + (0.25 if luck > 0.8 and own.count(face) == 0 else 0.0)
		if chance > hope:
			hope = chance
			best = [many, face]
	return best


## The chance that this many of the other dice show one number.
static func _at_least(need: int, dice: int) -> float:
	if need <= 0:
		return 1.0
	var sum := 0.0
	for k in range(need, dice + 1):
		var ways := 1.0
		for i in k:
			ways = ways * (dice - i) / (i + 1.0)
		sum += ways * pow(1.0 / 6.0, k) * pow(5.0 / 6.0, dice - k)
	return sum


# --- What it looks like ---

func happen(what: String, data: Variant) -> void:
	match what:
		"show":
			var was := _heard  # on the host "shown" has changed already
			shown = data
			_heard = (shown.bid as Array).duplicate()
			if shown.phase == "bid":
				if shown.bid != was and not (shown.bid as Array).is_empty():
					game.sounds.play_at("clunk", position + Vector3.UP, -3.0)
				if _my_turn():
					_saying = _lowest()
					game.sounds.play("ready", -14.0)
			_lay()
		"yours":
			hidden = data
			_lay()
		"rolled":
			game.sounds.play_at("dice", position + Vector3.UP)
			for one: Dictionary in shown.players:
				var cup: Node3D = _cups[one.seat]
				var shaking := cup.create_tween()
				for i in 6:
					shaking.tween_property(cup, "rotation:z", 0.24 if i % 2 else -0.24, 0.06)
				shaking.tween_property(cup, "rotation:z", 0.0, 0.06)
		"lifted":
			game.sounds.play_at("critical" if data.right else "grunt", position + Vector3.UP, -5.0)
			game.sounds.play_at("clunk", position + Vector3.UP, 0.0)
			if data.caller in _regulars:
				_regulars[data.caller].slap() if _regulars[data.caller].has_method("slap") else null
		"back":
			_paid = 0
			pay(ANTE)
		"won":
			_paid = 0
			pay(data)
			game.sounds.play("win", -8.0)
		"over":
			if _paid > 0:
				_paid = 0
				game.sounds.play("fizzle", -6.0)
			if data in _regulars:
				game.sounds.play_at("cackle", position + Vector3.UP, -6.0)


func _lowest() -> Array:
	var bid: Array = shown.bid
	if bid.is_empty():
		return [1, 2]
	return [bid[0], bid[1] + 1] if bid[1] < 6 else [mini(bid[0] + 1, _all_dice()), bid[1] if bid[0] < _all_dice() else 6]


func _lay() -> void:
	for old in _laid.get_children():
		old.free()
	var on := {}
	for one: Dictionary in shown.players:
		on[one.seat] = one
	for seat: int in _cups:
		var open: bool = shown.phase == "open" and seat in shown.open
		var own: bool = seat == _seat and not _mine().is_empty() and shown.phase == "bid"
		var cup: Node3D = _cups[seat]
		cup.visible = seat in on or shown.phase in ["idle", "ante", "over"]
		var to := _cup_spot(seat) + (_out(seat) * 0.3 + Vector3(0, 0.0, 0) if own else _beside(seat) * 0.5 if open else Vector3.ZERO)
		cup.create_tween().set_trans(Tween.TRANS_SINE).tween_property(cup, "position", to, 0.25)
		cup.create_tween().tween_property(cup, "rotation:x", 0.0, 0.2)
		var dice: Array = shown.open.get(seat, []) if open else hidden if own else []
		for i in dice.size():
			var hit: bool = open and dice[i] == shown.bid[1]
			_die(_cup_spot(seat) + _beside(seat) * (i - (dice.size() - 1) / 2.0) * 0.2, PLACES[seat] + 0.1 * sin(i * 3.0), dice[i], hit, open and not hit)
	if seated and shown.phase == "bid" and not _mine().is_empty() and _my_turn():
		_row(_saying, _out(_seat) * 0.5, true)
	if shown.phase in ["bid", "open"] and not (shown.bid as Array).is_empty():
		_row(shown.bid, -_out(_seat) * 0.16, false)
	coins(_laid, Vector3(0.55, TOP, -0.1) if seated and absf(PLACES[_seat]) < 0.5 else _beside(_seat) * 0.62 + Vector3.UP * TOP, shown.pot)
	if shown.phase == "bid":  # a stub of candle stands before whoever has to speak
		var spot_ := _out(shown.players[shown.at].seat) * 0.68 + _beside(shown.players[shown.at].seat) * 0.34 + Vector3.UP * TOP
		part(_laid, cone(0.03, 0.04, 0.09, 7), paint(Color(0.9, 0.85, 0.7)), spot_ + Vector3.UP * 0.045)
		part(_laid, ball(), paint(Color(1.0, 0.65, 0.25), 3.0), spot_ + Vector3.UP * 0.13, Vector3.ZERO, Vector3(0.05, 0.1, 0.05))


static func _beside(seat: int) -> Vector3:
	return Vector3(cos(PLACES[seat]), 0, -sin(PLACES[seat]))


## So many dice of one number, side by side, turned your way.
func _row(bid: Array, where: Vector3, yours: bool) -> void:
	var side := _beside(_seat)
	for i in int(bid[0]):
		var across := mini(bid[0], 6)
		var spot_ := where + side * ((i % 6) - (across - 1) / 2.0) * 0.175 - _out(_seat) * 0.175 * (i / 6)
		var bobbing := 0.05 if yours else 0.0
		_die(spot_ + Vector3.UP * (TOP + bobbing), PLACES[_seat], bid[1], yours, false)


func _die(where: Vector3, angle: float, face: int, bright: bool, dull: bool) -> void:
	var die := Node3D.new()
	die.position = where + Vector3.UP * DIE / 2.0
	die.rotation.y = angle
	_laid.add_child(die)
	build_die(die, face, bright, dull)


static func build_die(die: Node3D, face: int, bright := false, dull := false) -> void:
	part(die, box(), paint(Color(1.0, 0.8, 0.4), 0.55) if bright else paint(Color(0.4, 0.37, 0.33)) if dull else paint(Color(0.9, 0.85, 0.72), 0.1), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * DIE)
	var ink := paint(Color(0.7, 0.1, 0.1) if face == 1 else Color(0.08, 0.06, 0.1))
	for pip: Vector2 in [[], [Vector2(0, 0)], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
			[Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]][face]:
		part(die, cone(0.02, 0.02, 0.006, 6), ink, Vector3(pip.x * 0.044, DIE / 2.0 + 0.002, pip.y * 0.044), Vector3.ZERO, Vector3.ONE * (1.5 if face == 1 else 1.0))


func _process(delta: float) -> void:
	_time += delta
	for seat: int in _regulars:
		_regulars[seat].animate(delta, Vector3.ZERO, false, false)
