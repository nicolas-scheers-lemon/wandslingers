class_name Fishing
extends GameTable
## The end of the jetty. Click to throw your line in, wait for the float to go under, and click before it is gone.
## Mostly boots.

const NIBBLE := Vector2(3.0, 9.0)
const QUICK := 1.4  # how long it stays under
const STANDS: Array[Vector3] = [Vector3(-0.35, 0, 0.45), Vector3(0.6, 0, 0.45), Vector3(-0.75, 0, 1.6), Vector3(0.8, 0, 1.7)]
## What there is in the sea, and how much of it.
const CATCH := {"boot": 42, "weed": 14, "coins": 24, "fish": 12, "bottle": 5, "crab": 5}
const LETTERS: Array[String] = [
	"The big one puts its head down after it bites. Hit it THEN.",
	"Never bet on the snail that looks at you.",
	"The mole cannot see his own cards. Nobody has told him.",
	"Help. I am in a tavern and I have washed four hundred plates.",
	"The owls know. They will not say what.",
	"If you find my left boot, it bites.",
	"Jump when the sea stands up.",
]

var _lines := {}  # who -> {seat, float, rod, string, state, time, at}
var _bites := {}  # host: who -> [state, seconds left]
var _mine := 0


func _ready() -> void:
	place = "jetty"
	position = LairCliffs.JETTY
	over_shoulder = true
	super()


func _exit_tree() -> void:
	super()


func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	if flat(me.global_position, position + Vector3(0, 0, 0.8)) > 1.9 or absf(me.global_position.y - position.y) > 1.5:
		return
	tag.hang(position + Vector3(0, 1.75, 0.2), key)
	if pressed:
		var taken := []
		for line: Dictionary in _lines.values():
			taken.append(line.seat)
		_mine = maxi(0, seat_for(me, STANDS.map(func(s: Vector3) -> Vector3: return position + s), taken))
		me.jump_to(position + STANDS[_mine] + Vector3.UP * 0.05)
		me.rotation.y = 0.0
		sit(position + STANDS[_mine] + Vector3(1.1, 2.7, 2.3), position + STANDS[_mine] * Vector3(1.6, 0, 0) + Vector3(0, -0.2, -5.0))


func tap() -> void:
	var line: Dictionary = _lines.get(multiplayer.get_unique_id(), {})
	ask("pull" if not line.is_empty() else "cast", _mine)


func wave() -> void:
	tap()


func left() -> void:
	ask("stop")


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	match what:
		"state":
			for other: int in _lines:
				tell("cast", [other, _lines[other].seat, _lines[other].at], who)
		"cast":
			var seat: int = data if data is int else 0
			if not _bites.has(who) and seat >= 0 and seat < STANDS.size():
				_bites[who] = ["wait", randf_range(NIBBLE.x, NIBBLE.y)]
				tell("cast", [who, seat, Vector3(STANDS[seat].x * 1.7 + randf_range(-0.6, 0.6), 0, randf_range(-6.0, -4.2))])
		"pull":
			if _bites.has(who):
				var got := draw(randi()) if _bites[who][0] == "bite" else ""
				_bites.erase(who)
				tell("up", [who, got, randi_range(3, 7), randi()])
		"stop":
			if _bites.has(who):
				_bites.erase(who)
				tell("up", [who, "", 0, 0])


static func draw(luck: int) -> String:
	var sum := 0
	for many: int in CATCH.values():
		sum += many
	var pick := luck % sum
	for what: String in CATCH:
		pick -= CATCH[what]
		if pick < 0:
			return what
	return "boot"


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for who: int in _bites.keys():
		var bite: Array = _bites[who]
		var p: Player = game.players.get(who)
		if p == null or flat(p.global_position, position) > 6.0:
			_bites.erase(who)
			tell("up", [who, "", 0, 0])
			continue
		bite[1] -= delta
		if bite[1] <= 0.0:
			if bite[0] == "wait":
				bite[0] = "bite"
				bite[1] = QUICK + 0.25
				tell("bite", who)
			else:
				bite[0] = "wait"
				bite[1] = randf_range(NIBBLE.x, NIBBLE.y)
				tell("gone", who)


# --- What everyone sees ---

func happen(what: String, data: Variant) -> void:
	match what:
		"cast":
			_cast(data[0], data[1], data[2])
		"bite", "gone":
			if _lines.has(data):
				_lines[data].state = "bite" if what == "bite" else "wait"
				if what == "bite":
					game.sounds.play_at("plop", _lines[data].float.global_position, 3.0)
					Effects.shockwave(game.effects, _lines[data].float.global_position, Color(0.7, 0.9, 1.0), 0.7)
		"up":
			_reel(data[0], data[1], data[2], data[3])


func _cast(who: int, seat: int, where: Vector3) -> void:
	_forget(who)
	var rod := Node3D.new()
	add_child(rod)
	rod.position = STANDS[seat] + Vector3(0.24, 1.0, -0.25)
	rod.rotation_degrees = Vector3(-52, -4, 0)
	var cane := paint(Color(0.55, 0.38, 0.18))
	for i in 4:
		part(rod, cone(0.012, 0.022 - 0.002 * i, 0.66, 5), cane, Vector3(0, 0.3 + 0.62 * i, -0.02 * i * i), Vector3(-2.0 * i, 0, 0))
	part(rod, cone(0.06, 0.06, 0.05, 8), paint(Color(0.35, 0.33, 0.36)), Vector3(0.05, 0.25, 0), Vector3(0, 0, 90))
	var bob := Node3D.new()
	add_child(bob)
	part(bob, ball(8), paint(Color(0.9, 0.16, 0.12), 0.5), Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE * 0.24)
	part(bob, ball(8), paint(Color(0.95, 0.93, 0.85), 0.4), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.23, 0.18, 0.23))
	part(bob, cone(0.015, 0.02, 0.22, 5), paint(Color(0.95, 0.93, 0.85), 0.4), Vector3(0, 0.2, 0))
	var string := part(self, cone(0.006, 0.006, 1.0, 3), paint(Color(0.85, 0.85, 0.8), 0.3))
	_lines[who] = {"seat": seat, "float": bob, "rod": rod, "string": string, "state": "fly", "time": 0.0, "at": where}
	game.sounds.play_at("throw", rod.global_position, -6.0)


func _forget(who: int) -> void:
	if _lines.has(who):
		for what: String in ["float", "rod", "string"]:
			_lines[who][what].queue_free()
		_lines.erase(who)


func _process(delta: float) -> void:
	for line: Dictionary in _lines.values():
		line.time += delta
		var tip: Vector3 = line.rod.transform * Vector3(0, 2.5, -0.2)
		var water := LairCliffs.SEA - position.y
		var bob: Node3D = line.float
		var spot: Vector3 = line.at + Vector3.UP * (water + 0.05 * sin(line.time * 1.9))
		if line.state == "fly":
			var part_ := clampf(line.time / 0.6, 0.0, 1.0)
			bob.position = tip.lerp(spot, part_) + Vector3.UP * sin(part_ * PI) * 1.6
			if part_ >= 1.0:
				line.state = "wait"
				game.sounds.play_at("plop", bob.global_position, -5.0)
		else:
			var under: float = 0.3 + 0.08 * sin(line.time * 31.0) if line.state == "bite" else 0.05 * maxf(0.0, sin(line.time * 0.8) - 0.8) * 5.0
			bob.position = bob.position.lerp(spot + Vector3.DOWN * under, minf(1.0, delta * 14.0))
		var way := bob.position + Vector3.UP * 0.2 - tip
		line.string.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), tip + way / 2.0)
		line.rod.rotation_degrees.x = lerpf(line.rod.rotation_degrees.x, -66.0 if line.state == "bite" else -52.0, minf(1.0, delta * 9.0))


func _reel(who: int, got: String, many: int, luck: int) -> void:
	if not _lines.has(who):
		return
	var from: Vector3 = _lines[who].float.position
	var to: Vector3 = STANDS[_lines[who].seat] + Vector3(0.1, 1.55, -1.1)
	_forget(who)
	game.sounds.play_at("reel", position + to, -3.0)
	if got == "":
		return
	game.sounds.play_at("splash", position + from, -4.0)
	var thing := build(got)
	add_child(thing)
	thing.position = from
	var flight := thing.create_tween()
	flight.tween_method(func(t: float) -> void:
		thing.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 1.3
		thing.rotation = Vector3(0, t * 9.0, sin(t * 14.0) * 0.4), 0.0, 1.0, 0.7)
	var own := who == multiplayer.get_unique_id()
	flight.tween_callback(func() -> void: _landed(got, many, luck, own, thing))
	flight.tween_property(thing, "rotation:y", 14.0, 1.7)
	flight.tween_property(thing, "position", from + Vector3(2.0, 0.0, 1.0), 0.45)
	flight.tween_callback(thing.queue_free)


func _landed(got: String, many: int, luck: int, own: bool, thing: Node3D) -> void:
	var where := thing.global_position
	match got:
		"boot":
			game.sounds.play_at("clunk", where, -9.0)
			if own:
				game.did("boot")
		"weed":
			game.sounds.play_at("splash", where, -9.0)
		"coins", "fish":
			Effects.glint(game.effects, where)
			if got == "fish":
				game.sounds.play_at("slap", where, -8.0)
			if own:
				pay(many if got == "coins" else 5, false)
		"bottle":
			game.sounds.play_at("clink", where)
			if own:
				game.hud.show_letter(LETTERS[luck % LETTERS.size()])
		"crab":
			game.sounds.play_at("snap", where)
			game.sounds.play_at("slap", where)
			if own:  # it lets go when you are off the jetty
				stand_up()
				game.hud.hurt()
				game.local_player().push(Vector3(0, 5.0, 9.0))


static func build(what: String) -> Node3D:
	var thing := Node3D.new()
	match what:
		"boot":
			SerpentLook._boot(thing, Vector3(0, -0.15, 0), 1.25)
		"weed":
			for i in 7:
				part(thing, box(), paint(Color(0.16, 0.36 + 0.03 * i, 0.16)), Vector3(0.05 * sin(i * 2.0), -0.12 - 0.03 * (i % 3), 0.05 * cos(i * 2.0)), Vector3(12 * sin(i), i * 50, 14 * cos(i * 1.7)), Vector3(0.05, 0.55, 0.02))
		"coins":
			part(thing, ball(8), paint(Color(0.45, 0.32, 0.18)), Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(0.36, 0.34, 0.36))
			for i in 6:
				part(thing, cone(0.055, 0.055, 0.018, 9), paint(Color(1.0, 0.72, 0.2), 0.5), Vector3(0.08 * sin(i * 1.1), 0.13 + 0.01 * i, 0.08 * cos(i * 1.1)), Vector3(25 * sin(i * 2.0), 0, 25 * cos(i * 3.0)))
		"fish":
			var scales := paint(Color(0.45, 0.62, 0.75), 0.15)
			part(thing, ball(9), scales, Vector3.ZERO, Vector3.ZERO, Vector3(0.18, 0.55, 0.3))
			part(thing, cone(0.02, 0.17, 0.2, 4), scales, Vector3(0, -0.34, 0), Vector3.ZERO, Vector3(0.3, 1, 1))
			for side: float in [-1.0, 1.0]:
				part(thing, ball(7), paint(Color(1.0, 0.95, 0.75), 0.4), Vector3(0.075 * side, 0.16, -0.06), Vector3.ZERO, Vector3.ONE * 0.12)
				part(thing, ball(6), paint(Color(0.02, 0.02, 0.03)), Vector3(0.115 * side, 0.16, -0.07), Vector3.ZERO, Vector3.ONE * 0.075)
		"bottle":
			part(thing, cone(0.1, 0.1, 0.34, 9), paint(Color(0.2, 0.55, 0.35), 0.35))
			part(thing, cone(0.035, 0.08, 0.16, 8), paint(Color(0.2, 0.55, 0.35), 0.35), Vector3(0, 0.25, 0))
			part(thing, cone(0.03, 0.035, 0.07, 6), paint(Color(0.6, 0.42, 0.25)), Vector3(0, 0.36, 0))
			part(thing, cone(0.05, 0.05, 0.26, 6), paint(Color(0.9, 0.82, 0.6), 0.5), Vector3(0, 0, -0.06))
		"crab":
			var shell := paint(Color(0.85, 0.24, 0.14), 0.1)
			part(thing, ball(9), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.52, 0.24, 0.36))
			for side: float in [-1.0, 1.0]:
				part(thing, cone(0.012, 0.016, 0.14, 5), shell, Vector3(0.09 * side, 0.15, -0.1))
				part(thing, ball(7), paint(Color(1, 0.97, 0.85), 0.4), Vector3(0.09 * side, 0.24, -0.1), Vector3.ZERO, Vector3.ONE * 0.1)
				part(thing, ball(6), paint(Color(0.02, 0.02, 0.03)), Vector3(0.09 * side, 0.24, -0.14), Vector3.ZERO, Vector3.ONE * 0.06)
				part(thing, ball(8), shell, Vector3(0.36 * side, 0.1, -0.2), Vector3(0, 24 * side, 0), Vector3(0.2, 0.17, 0.28))
				for k in 3:
					part(thing, cone(0.0, 0.02, 0.26, 4), shell, Vector3(0.3 * side, -0.08, 0.02 + 0.09 * k), Vector3(0, 0, (118 + 8 * k) * -side))
	return thing
