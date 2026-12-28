class_name Daruma
extends Yokai
## A round doll that always gets up again. It rolls at you until it topples over the rim of its own path, and only on its
## back can anything hurt it. Every time it stands up it is angrier: one more roll, one more bounce.

const ROLL := {"wind": 0.95, "again": 0.8, "speed": 9.5, "faster": 1.2, "damage": 20.0, "reach": 1.65}
const DOWN := 5.0  # seconds on its back
const HOPS := {"wind": 0.55, "up": 7.0, "speed": 4.5, "ring": 9.5, "ring_damage": 11.0, "lasts": 0.85, "damage": 18.0, "reach": 2.1}
const DOLLS := {"many": 22, "wait": 1.1, "between": 0.14, "size": 1.05, "damage": 12.0}

var level := 0  # how often it had to get up
var _rolls := 0
var _hops := 0


func says(what: String) -> String:
	return {"rev": "grunt", "roll": "tumble", "tipped": "stomp", "rise": "oni", "squat": "grunt", "chant": "gong"}.get(what, "")


func armoured() -> bool:
	return state != "tipped"


func bears(amount: float, _blast: bool) -> float:
	return amount if state == "tipped" or amount > 900.0 else 0.0


func is_airborne() -> bool:
	return state == "hop"


func act(what: String) -> void:
	super(what)
	if what == "rise":
		level = mini(level + 1, 3)
		(look as DarumaLook).level = level


func _scheme(delta: float) -> void:
	var prey := _prey()
	var gap := _flat_to(prey.global_position) if prey else _flat_to(home)
	match state:
		"rev":  # it spins on the spot
			_face(_aim, delta, 9.0)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_had.clear()
				rotation.y = atan2(-_aim.x, -_aim.z)
				_enter("roll", 4.0)
		"roll":
			_go(_aim, ROLL.speed + ROLL.faster * level, delta)
			for foe in game.foes_of(peer_id):
				var away := foe.global_position - global_position
				if not _had.has(foe.peer_id) and Vector2(away.x, away.z).length() < ROLL.reach and absf(away.y) < 2.2:
					_had[foe.peer_id] = true
					var side := _aim.cross(Vector3.UP) * (1.0 if away.dot(_aim.cross(Vector3.UP)) > 0.0 else -1.0)
					_hit(foe, ROLL.damage, side * 9.0 + _aim * 4.0 + Vector3.UP * 5.0)
			var out := _flat_to(home) * -1.0
			if _left <= 0.0 or out.length() > roam - 0.7 and out.dot(_aim) > 0.0:
				_rolls -= 1
				if _rolls > 0 and prey:
					_aim_at(gap, ROLL.again)
				else:
					_enter("tipped", DOWN - 0.5 * level)
		"tipped":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_enter("rise", 0.8)
		"rise":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				game.climb.server_ring(global_position, HOPS.ring + 1.0, HOPS.ring_damage, HOPS.lasts, Color(1.0, 0.25, 0.12))
				_next = 0.7
				_enter("walk", 0.0)
		"squat":
			_face(gap, delta, 7.0)
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				velocity.y = HOPS.up
				_aim = gap.limit_length(HOPS.speed * 0.85) / 0.85
				_enter("hop", 0.85)
		"hop":
			_go(_aim, 1.0, delta)
			if _left < 0.5 and is_on_floor() or _left < -1.0:
				_land()
		"land":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_hops -= 1
				if _hops > 0 and prey:
					_enter("squat", HOPS.wind * 0.6)
				else:
					_next = 0.7
					_enter("walk", 0.0)
		"chant":
			_go(Vector3.ZERO, 0.0, delta)
			if _left <= 0.0:
				_next = 0.6
				_enter("walk", 0.0)
		_:
			_face(gap, delta, 4.0)
			_go(gap.normalized() if gap.length() > 2.6 else Vector3.ZERO, KINDS.daruma.speed, delta)
			if prey and _next <= 0.0:
				_tricks += 1
				match _tricks % 4:
					2:
						_hops = mini(2 + level, 4)
						_enter("squat", HOPS.wind)
					0: _call_the_dolls()
					_:
						_rolls = mini(1 + level, 3)
						_aim_at(gap, ROLL.wind)


## Everybody sees which way it is going to go.
func _aim_at(gap: Vector3, wait: float) -> void:
	_aim = gap.normalized() if gap.length() > 0.1 else -global_basis.z
	var yaw := atan2(-_aim.x, -_aim.z)
	game.climb.marks.lay.rpc(peer_id, "roll", home.y, [[global_position.x, global_position.z, yaw, _room(global_position, yaw, 24.0), 1.2, wait]], wait, 0.0)
	_enter("rev", wait)


func _land() -> void:
	velocity = Vector3.ZERO
	_enter("land", 0.45)
	game.climb.server_ring(global_position, HOPS.ring, HOPS.ring_damage, HOPS.lasts)
	for foe in game.foes_of(peer_id):
		var away := foe.global_position - global_position
		if Vector2(away.x, away.z).length() < HOPS.reach and absf(away.y) < 1.6:
			game.climb._rings[-1].had[foe.peer_id] = true
			_hit(foe, HOPS.damage, (away * Vector3(1, 0, 1)).normalized() * 11.0 + Vector3.UP * 5.0)


## Its whole family comes down from the sky, in a spiral round it.
func _call_the_dolls() -> void:
	var marks := []
	var arms := 2 if level == 0 else 3
	var first := randf() * TAU
	for i: int in DOLLS.many:
		for arm in arms:
			var turn := first + _turn * i * 0.38 + TAU * arm / arms
			var spot := global_position + Vector3(sin(turn), 0, cos(turn)) * (1.9 + 0.4 * i)
			if ((spot - home) * Vector3(1, 0, 1)).length() < roam + 0.4:
				marks.append([spot.x, spot.z, 0.0, DOLLS.size, 0.0, DOLLS.wait + DOLLS.between * i])
	_turn = -_turn
	game.climb.marks.lay.rpc(peer_id, "doll", home.y, marks, DOLLS.wait, DOLLS.damage)
	_enter("chant", DOLLS.wait + DOLLS.between * DOLLS.many + 0.3)
