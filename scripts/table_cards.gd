class_name TableCards
extends GameTable
## Blackjack against a mole, who has to hold his cards right up to his nose. Tap the table for coins, wave your wand and
## he deals; then a tap is a card and a wave is enough. The slate always says what the two do now. Up to four of you
## against the house, all at the same time.

const BET := 5
const MOST := 20
const SPOTS: Array[float] = [0.22, -0.42, 0.86, -1.06]  # which way from the table each of you stands
const TOP := 0.985
const DEAL_AFTER := 10.0  # when somebody is ready and the others are not
const FORGOTTEN := 60.0
const CARD := 0.38  # between two cards when he deals
const CALM := 0.45  # what you meant for the last thing does not count for the next
const THINK := 30.0
const RED := Color(0.75, 0.16, 0.18)
const INK := Color(0.12, 0.1, 0.2)

var dealer := MoleLook.new()

## What everyone sees: phase, hands (who -> {seat, bet, ready, cards, done}), house (his cards, -1 is face down).
var shown := {"phase": "idle", "hands": {}, "house": []}

var _deck: Array[int] = []  # host only, as is the rest
var _house: Array[int] = []
var _wait := 0.0
var _laid := Node3D.new()
var _drawn := {}  # which cards lie there already, so that only new ones slide in
var _staked := 0  # yours, until it is settled
var _to_deal := []  # who still gets a card, in turn; 0 is the house
var _piles := {}  # who -> their coins
var _words: Label3D
var _sum: Label3D  # your own
var _since := 0  # when a tap began to mean something else


func _ready() -> void:
	place = "cards"
	position = LairTavern.BLACKJACK
	super()
	dealer.position = Vector3(0, 0, -2.0)
	dealer.rotation.y = PI
	add_child(dealer)
	add_child(_laid)
	var pack := Node3D.new()
	pack.position = Vector3(0.95, TOP, -0.75)
	pack.rotation_degrees.y = 24
	add_child(pack)
	for i in 5:
		part(pack, box(), paint(Color(0.42, 0.12, 0.2) if i == 4 else Color(0.85, 0.8, 0.68)), Vector3(0, 0.012 + 0.02 * i, 0), Vector3(0, i * 2.0, 0), Vector3(0.22, 0.02, 0.3))
	_words = slate(Vector3(-0.98, TOP, -0.72), 0.3, "tap\nwave")
	_write()


func _exit_tree() -> void:
	super()
	if _staked > 0:  # called away in the middle of it
		game.profile.earn(_staked)
		game.profile.gamble(_staked)


static func spot(seat: int) -> Vector3:
	return LairTavern.BLACKJACK + Vector3(sin(SPOTS[seat]), 0, cos(SPOTS[seat])) * 2.25


static func points(cards: Array) -> int:
	var sum := 0
	var aces := 0
	for card: int in cards:
		if card < 0:
			continue
		var rank := card % 13 + 1
		sum += mini(rank, 10) if rank > 1 else 11
		aces += 1 if rank == 1 else 0
	while sum > 21 and aces > 0:
		sum -= 10
		aces -= 1
	return sum


## What you get back for this bet.
static func worth(cards: Array, house: Array, bet: int) -> int:
	var mine := points(cards)
	var his := points(house)
	if mine > 21:
		return 0
	if mine == 21 and cards.size() == 2 and not (his == 21 and house.size() == 2):
		return bet * 5 / 2
	if his > 21 or mine > his:
		return bet * 2
	return bet if mine == his else 0


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	if flat(me.global_position, position) > 2.9 or me.global_position.z < position.z - 0.6:
		return
	tag.hang(position + Vector3(0, 1.55, 0.6), key)
	if not pressed:
		return
	var taken := []
	for who: int in shown.hands:
		if who != me.peer_id:
			taken.append(shown.hands[who].seat)
	var seat: int = shown.hands[me.peer_id].seat if shown.hands.has(me.peer_id) else seat_for(me, range(4).map(spot), taken)
	if seat >= 0:
		me.jump_to(spot(seat))
		me.rotation.y = SPOTS[seat]
		_seat = seat
		var out := Vector3(sin(SPOTS[seat]), 0, cos(SPOTS[seat]))
		sit(position + out * 1.72 + Vector3.UP * 2.12, position + Vector3(0, 1.02, -0.45) + out * 0.2)


var _seat := 0
var _seen := "idle"


func _hand() -> Dictionary:
	return shown.hands.get(multiplayer.get_unique_id(), {})


func tap() -> void:
	var mine := _hand()
	if Time.get_ticks_msec() - _since < CALM * 1000.0:
		return
	if shown.phase in ["idle", "bets"] or shown.phase == "done" and _staked == 0:
		if shown.phase == "done":
			mine = {}
		if (mine.get("bet", 0) as int) + BET <= MOST and _staked + BET <= MOST:
			if stake(BET):
				_staked += BET
				ask("bet", _seat)
			else:
				dealer.shake()
	elif shown.phase == "play" and not mine.is_empty() and not mine.done:
		ask("card")


func wave() -> void:
	if shown.phase == "bets" and not _hand().is_empty() and not _hand().ready:
		game.sounds.play("throw", -12.0)
		ask("ready")
	elif shown.phase == "play" and not _hand().is_empty() and not _hand().done:
		game.sounds.play("throw", -12.0)
		ask("stop")


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	var hands: Dictionary = shown.hands
	match what:
		"state":
			tell("show", shown, who)
		"bet":
			var seat: int = data if data is int else 0
			if shown.phase == "done":  # on with the next one
				shown = {"phase": "idle", "hands": {}, "house": []}
				hands = shown.hands
			for other: int in hands:
				if other != who and hands[other].seat == seat:
					seat = -1
			if not shown.phase in ["idle", "bets"] or seat < 0 or seat > 3 or hands.has(who) and hands[who].bet >= MOST:
				tell("pay", {"coins": BET, "back": true}, who)
				return
			if not hands.has(who):
				hands[who] = {"seat": seat, "bet": 0, "ready": false, "cards": [], "done": false}
			hands[who].bet += BET
			shown.phase = "bets"
			_wait = minf(_wait, DEAL_AFTER) if hands.values().any(func(h: Dictionary) -> bool: return h.ready) else FORGOTTEN
			tell("show", shown)
		"ready":
			if shown.phase == "bets" and hands.has(who):
				hands[who].ready = true
				_wait = 0.0 if hands.values().all(func(h: Dictionary) -> bool: return h.ready) else minf(_wait, DEAL_AFTER)
				tell("show", shown)
		"card":
			if shown.phase == "play" and hands.has(who) and not hands[who].done:
				hands[who].cards.append(_deck.pop_back())
				if points(hands[who].cards) >= 21:
					hands[who].done = true
				_after()
		"stop":
			if shown.phase == "play" and hands.has(who) and not hands[who].done:
				hands[who].done = true
				_after()


func _after() -> void:
	if shown.hands.values().all(func(h: Dictionary) -> bool: return h.done):
		shown.phase = "house"
		_wait = 1.1
	tell("show", shown)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or shown.phase == "idle":
		return
	for who: int in shown.hands.keys():
		if not game.players.has(who):
			shown.hands.erase(who)
	if shown.hands.is_empty():
		_clear()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	match shown.phase:
		"bets":
			_deck.assign(range(52))
			_deck.shuffle()
			_house = [_deck.pop_back(), _deck.pop_back()]
			shown.phase = "deal"
			_to_deal = shown.hands.keys() + [0] + shown.hands.keys() + [0]
			tell("show", shown)
		"deal":  # one by one: everybody, himself, and round again
			while not _to_deal.is_empty() and _to_deal[0] != 0 and not shown.hands.has(_to_deal[0]):
				_to_deal.pop_front()
			if not _to_deal.is_empty():
				var to: int = _to_deal.pop_front()
				if to == 0:
					shown.house.append(-1 if (shown.house as Array).size() == 1 else _house[0])
				else:
					shown.hands[to].cards.append(_deck.pop_back())
				_wait = CARD
				tell("show", shown)
				return
			for hand: Dictionary in shown.hands.values():
				hand.done = points(hand.cards) == 21
			shown.phase = "play"
			_wait = THINK
			_after()
		"play":  # somebody fell asleep
			for hand: Dictionary in shown.hands.values():
				hand.done = true
			_after()
		"house":
			var up: Array = shown.house
			_wait = 1.1
			if -1 in up:
				shown.house = _house.duplicate()
			elif points(_house) < 17 and shown.hands.values().any(func(h: Dictionary) -> bool: return points(h.cards) <= 21):
				_house.append(_deck.pop_back())
				shown.house = _house.duplicate()
			else:
				shown.phase = "done"
				_wait = 8.0
				for who: int in shown.hands:
					tell("pay", {"coins": worth(shown.hands[who].cards, _house, shown.hands[who].bet)}, who)
			tell("show", shown)
		"done":
			_clear()


func _clear() -> void:
	shown = {"phase": "idle", "hands": {}, "house": []}
	tell("show", shown)


# --- What it looks like ---

func happen(what: String, data: Variant) -> void:
	match what:
		"show":
			var before := _seen  # on the host "shown" has changed already
			shown = data
			_seen = shown.phase
			if _seen != before and _seen in ["play", "done"]:
				_since = Time.get_ticks_msec()
			_lay()
			_write()
			if shown.phase == "done" and before != "done":
				_settle()
				var his := points(shown.house)
				var lost: bool = shown.hands.values().any(func(h: Dictionary) -> bool: return worth(h.cards, shown.house, h.bet) > h.bet)
				dealer.grumble() if lost else dealer.chuckle()
				game.sounds.play_at("mole", dealer.global_position + Vector3.UP * 1.4, 0.0 if his <= 21 else 3.0)
		"pay":
			_staked = maxi(0, _staked - BET) if data.get("back", false) else 0
			if data.coins > 0:
				pay(data.coins)
				if not data.get("back", false):
					Effects.burst(game.effects, position + Vector3(sin(SPOTS[_seat]), 1.2, cos(SPOTS[_seat])) * Vector3(1.0, 1, 1.0), Color(1.0, 0.8, 0.3), 0.8)
			else:
				game.sounds.play("fizzle", -8.0)


func _lay() -> void:
	for old in _laid.get_children():
		old.free()
	_piles.clear()
	_sum = null
	var there := {}
	for i in (shown.house as Array).size():
		var key := "h%d.%d" % [i, shown.house[i]]
		there[key] = true
		_card(shown.house[i], Vector3(-0.32 + i * 0.29, TOP, -0.62), 0.0, i, not _drawn.has(key))
	dealer.hold(shown.phase in ["play", "house"])
	if not (shown.house as Array).is_empty():
		_chalk_sum(shown.house, Vector3(-0.32, TOP + 0.01, -0.33), 0.0)
	for who: int in shown.hands:
		var hand: Dictionary = shown.hands[who]
		var angle: float = SPOTS[hand.seat]
		var out := Vector3(sin(angle), 0, cos(angle))
		var side := Vector3(cos(angle), 0, -sin(angle))
		for i in (hand.cards as Array).size():
			var key := "%d.%d" % [who, hand.cards[i]]
			there[key] = true
			_card(hand.cards[i], out * 0.78 + side * (-0.32 + i * 0.17) + Vector3.UP * (TOP + 0.004 * i) + out * 0.05 * (i % 2), angle, i, not _drawn.has(key))
		var pile := Node3D.new()
		pile.position = out * 0.92 + side * 0.42 + Vector3.UP * TOP
		_laid.add_child(pile)
		coins(pile, Vector3.ZERO, hand.bet)
		_piles[who] = pile
		if not (hand.cards as Array).is_empty():
			var sum := _chalk_sum(hand.cards, out * 0.82 - side * 0.56 + Vector3.UP * (TOP + 0.01), angle)
			if who == multiplayer.get_unique_id():
				_sum = sum
	_drawn = there


func _chalk_sum(cards: Array, where: Vector3, angle: float) -> Label3D:
	var much := points(cards)
	var sum := WoodenTag.chalk(0.018)
	sum.text = str(much)
	sum.position = where
	sum.rotation = Vector3(-PI / 2.0, angle, 0)
	sum.modulate = Color(0.95, 0.35, 0.3) if much > 21 else Color(1.0, 0.85, 0.4) if much == 21 else Color(0.85, 0.9, 0.8)
	_laid.add_child(sum)
	return sum


## What you can do, or how it ended.
func _write() -> void:
	var mine := _hand()
	var words := "tap: bet %d" % BET
	match shown.phase:
		"bets":
			if not mine.is_empty():
				words = "wait for\nthe others" if mine.ready else "wave: deal" if mine.bet >= MOST else "tap: more\nwave: deal"
		"deal": words = "..."
		"play":
			if mine.is_empty() or mine.done:
				words = "too many!" if not mine.is_empty() and points(mine.cards) > 21 else "wait for\nthe others"
			else:
				words = "tap: card\nwave: stop"
		"house": words = "too many!" if not mine.is_empty() and points(mine.cards) > 21 else "his turn"
		"done":
			if not mine.is_empty():
				var back := worth(mine.cards, shown.house, mine.bet)
				words = "you win %d" % (back - mine.bet) if back > mine.bet else "a draw" if back == mine.bet else "he wins"
				words += "\ntap: again"
	_words.text = words
	_words.modulate = Color(1.0, 0.85, 0.4) if words.begins_with("you win") else Color(0.92, 0.9, 0.82)


## The coins go where they belong: his come over to yours, or yours go to him.
func _settle() -> void:
	for who: int in shown.hands:
		var hand: Dictionary = shown.hands[who]
		var back := worth(hand.cards, shown.house, hand.bet)
		var pile: Node3D = _piles[who]
		var his := Vector3(0.55, TOP, -0.95)
		if back < hand.bet:
			pile.create_tween().set_trans(Tween.TRANS_QUAD).tween_property(pile, "position", his, 0.7).set_delay(0.5)
		elif back > hand.bet:
			var won := Node3D.new()
			won.position = his
			_laid.add_child(won)
			coins(won, Vector3.ZERO, back - hand.bet)
			var to := pile.position + Vector3(sin(SPOTS[hand.seat]), 0, cos(SPOTS[hand.seat])) * 0.16
			won.create_tween().set_trans(Tween.TRANS_QUAD).tween_property(won, "position", to, 0.7).set_delay(0.5)


## While it is up to you, your number breathes.
func _process(_delta: float) -> void:
	if is_instance_valid(_sum) and shown.phase == "play" and not _hand().is_empty() and not _hand().done:
		_sum.scale = Vector3.ONE * (1.15 + 0.15 * sin(Time.get_ticks_msec() / 220.0))


## Rank 1 to 13, and four suits: moons, stars, leaves and flames.
func _card(card: int, where: Vector3, angle: float, nth: int, fresh: bool) -> void:
	var sheet := Node3D.new()
	sheet.position = where + Vector3.UP * 0.008
	sheet.rotation = Vector3(0, angle + 0.06 * sin(nth * 2.3 + card), 0)
	_laid.add_child(sheet)
	build_card(sheet, card)
	if fresh:
		var to := sheet.position
		sheet.position = Vector3(0.95, TOP + 0.2, -0.75)
		sheet.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(sheet, "position", to, 0.28)
		game.sounds.play_at("card", global_position + where, -4.0)


static func build_card(to: Node3D, card: int) -> void:
	part(to, box(), paint(Color(0.9, 0.85, 0.72) if card >= 0 else Color(0.42, 0.12, 0.2), 0.12), Vector3.ZERO, Vector3.ZERO, Vector3(0.24, 0.012, 0.33))
	if card < 0:
		part(to, cone(0.08, 0.08, 0.006, 4), paint(Color(0.85, 0.65, 0.3)), Vector3(0, 0.007, 0))
		return
	var suit := card / 13
	var rank := card % 13 + 1
	var color := RED if suit in [1, 3] else INK
	var name_ := WoodenTag.chalk(0.0145)
	name_.text = {1: "A", 11: "J", 12: "Q", 13: "K"}.get(rank, str(rank))
	name_.modulate = color
	name_.rotation.x = -PI / 2.0
	name_.position = Vector3(-0.025, 0.012, -0.06)
	to.add_child(name_)
	var spot_ := Vector3(0.05, 0.009, 0.1)
	var skin := paint(color)
	match suit:
		0:  # a moon
			part(to, cone(0.045, 0.045, 0.008, 12), skin, spot_)
			part(to, cone(0.038, 0.038, 0.01, 12), paint(Color(0.9, 0.85, 0.72), 0.12), spot_ + Vector3(0.022, 0.0005, 0))
		1:  # a star
			for turn_: float in [0.0, 60.0]:
				part(to, cone(0.052, 0.052, 0.008, 3), skin, spot_, Vector3(0, turn_, 0))
		2:  # a leaf
			part(to, cone(0.045, 0.045, 0.008, 8), skin, spot_, Vector3(0, 40, 0), Vector3(0.6, 1, 1.25))
			part(to, box(), skin, spot_ + Vector3(-0.03, 0, 0.045), Vector3(0, 40, 0), Vector3(0.012, 0.008, 0.05))
		3:  # a flame
			part(to, cone(0.042, 0.042, 0.008, 8), skin, spot_ + Vector3(0, 0, 0.014))
			part(to, cone(0.04, 0.04, 0.008, 3), skin, spot_ + Vector3(0, 0, -0.024), Vector3(0, 180, 0), Vector3(0.8, 1, 1.3))
