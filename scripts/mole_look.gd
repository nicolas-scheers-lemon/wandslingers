class_name MoleLook
extends Node3D
## The dealer. Sees nothing without his cards against his nose, and not much with them. Faces -Z, feet at the origin.

var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _fan := Node3D.new()
var _time := 0.0
var _up := 0.0  # how far the cards are up
var _holding := false
var _shaking := 0.0
var _laughing := 0.0


func _ready() -> void:
	var fur := LairPlace.paint(Color(0.17, 0.15, 0.19))
	var pink := LairPlace.paint(Color(0.86, 0.5, 0.52))
	var vest := LairPlace.paint(Color(0.42, 0.12, 0.2))
	var gold := LairPlace.paint(Color(0.85, 0.62, 0.22), 0.3)
	Arena.wear(fur)
	Arena.wear(vest)
	for m: StandardMaterial3D in [fur, vest]:
		m.uv1_world_triplanar = false
	LairPlace.part(self, LairPlace.box(), LairPlace.paint(Color(0.3, 0.19, 0.12)), Vector3(0, 0.16, 0), Vector3.ZERO, Vector3(1.0, 0.32, 0.8))  # or nobody would see him
	LairPlace.part(self, LairPlace.ball(10), fur, Vector3(0, 0.92, 0), Vector3.ZERO, Vector3(0.95, 1.25, 0.86))
	LairPlace.part(self, LairPlace.ball(10), vest, Vector3(0, 0.86, -0.02), Vector3.ZERO, Vector3(0.98, 0.95, 0.9))
	for i in 3:
		LairPlace.part(self, LairPlace.ball(), gold, Vector3(0, 0.7 + i * 0.16, -0.46), Vector3.ZERO, Vector3.ONE * 0.06)
	_head.position = Vector3(0, 1.45, -0.05)
	add_child(_head)
	LairPlace.part(_head, LairPlace.ball(10), fur, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.66, 0.58, 0.66))
	LairPlace.part(_head, LairPlace.cone(0.09, 0.24, 0.36, 9), fur, Vector3(0, -0.02, -0.4), Vector3(-82, 0, 0))
	LairPlace.part(_head, LairPlace.ball(), pink, Vector3(0, 0.0, -0.6), Vector3.ZERO, Vector3(0.17, 0.14, 0.14))
	for side: float in [-1.0, 1.0]:
		# Glasses like bottle ends, and behind them hardly anything
		LairPlace.part(_head, LairPlace.cone(0.135, 0.135, 0.05, 12), gold, Vector3(0.15 * side, 0.13, -0.29), Vector3(90, 0, 0))
		LairPlace.part(_head, LairPlace.cone(0.112, 0.112, 0.06, 12), LairPlace.paint(Color(0.75, 0.86, 0.9), 0.55), Vector3(0.15 * side, 0.13, -0.295), Vector3(90, 0, 0))
		LairPlace.part(_head, LairPlace.ball(), LairPlace.paint(Color(0.03, 0.03, 0.04)), Vector3(0.14 * side, 0.12, -0.33), Vector3.ZERO, Vector3(0.05, 0.05, 0.02))
		for k in 3:
			LairPlace.part(_head, LairPlace.cone(0.004, 0.008, 0.26, 4), LairPlace.paint(Color(0.7, 0.66, 0.6)), Vector3(0.2 * side, -0.04 + 0.03 * k, -0.48), Vector3(0, 0, (72 + 14 * k) * side))
		var arm := Node3D.new()
		arm.position = Vector3(0.44 * side, 1.12, -0.12)
		add_child(arm)
		_arms.append(arm)
		LairPlace.part(arm, LairPlace.cone(0.1, 0.13, 0.42, 7), fur, Vector3(0, -0.02, -0.18), Vector3(-80, 0, 0))
		LairPlace.part(arm, LairPlace.ball(), pink, Vector3(0, -0.02, -0.44), Vector3.ZERO, Vector3(0.26, 0.12, 0.24))
		for k in 4:  # claws for digging, not for dealing
			LairPlace.part(arm, LairPlace.cone(0.0, 0.028, 0.16, 5), LairPlace.paint(Color(0.9, 0.84, 0.7)), Vector3((k - 1.5) * 0.055, -0.03, -0.6), Vector3(-95, 0, (k - 1.5) * 12))
	# A visor, green
	LairPlace.part(_head, LairPlace.cone(0.33, 0.35, 0.09, 12), LairPlace.paint(Color(0.1, 0.32, 0.2)), Vector3(0, 0.24, -0.02))
	LairPlace.part(_head, LairPlace.cone(0.3, 0.3, 0.025, 12), LairPlace.paint(Color(0.15, 0.55, 0.32), 0.4), Vector3(0, 0.24, -0.28), Vector3(14, 0, 0), Vector3(1, 1, 0.85))
	add_child(_fan)
	for i in 2:
		var card := Node3D.new()
		card.rotation_degrees = Vector3(-90, 0, 16 - 32 * i)
		card.position = Vector3(0.06 - 0.12 * i, 0, 0.01 * i)
		_fan.add_child(card)
		TableCards.build_card(card, -1)
	_fan.scale = Vector3.ONE * 0.9


func hold(on: bool) -> void:
	_holding = on


func shake() -> void:
	_shaking = 1.0


func chuckle() -> void:
	_laughing = 1.6


func grumble() -> void:
	_shaking = 1.4


func _process(delta: float) -> void:
	_time += delta
	_up = move_toward(_up, 1.0 if _holding else 0.0, delta * 2.5)
	_shaking = maxf(0.0, _shaking - delta)
	_laughing = maxf(0.0, _laughing - delta)
	var sniff := sin(_time * 9.0) * 0.012 * maxf(0.0, sin(_time * 0.9))
	_head.position.y = 1.45 + sniff + absf(sin(_time * 14.0)) * 0.05 * minf(1.0, _laughing)
	_head.rotation = Vector3(0.12 * _up + sin(_time * 0.7) * 0.05, sin(_time * 0.43) * 0.25 * (1.0 - _up) + sin(_time * 13.0) * 0.3 * minf(1.0, _shaking), 0.04 * sin(_time * 0.6))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation = Vector3(lerpf(-0.25 + 0.05 * sin(_time * 1.3 + i), 0.62, _up), side * lerpf(-0.1, 0.5, _up), 0)
	_fan.visible = _up > 0.05
	_fan.position = Vector3(0.02, lerpf(1.0, 1.42, _up), lerpf(-0.6, -0.76, _up))  # as near as they will go
	_fan.rotation = Vector3(-0.1, 0.05 * sin(_time), 0)
