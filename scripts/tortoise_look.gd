class_name TortoiseLook
extends Node3D
## The teacher: a very old tortoise with a mortarboard, and an apple on top of it. Faces -Z, feet at the origin.

var apple := Node3D.new()

var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _time := 0.0
var _nodding := 0.0
var _shaking := 0.0
var _clapping := 0.0
var _calling := 0.0


func _ready() -> void:
	var skin := LairPlace.paint(Color(0.45, 0.5, 0.29))
	var belly := LairPlace.paint(Color(0.72, 0.62, 0.38))
	var shell := LairPlace.paint(Color(0.36, 0.23, 0.13))
	var plate := LairPlace.paint(Color(0.55, 0.38, 0.18))
	var black := LairPlace.paint(Color(0.12, 0.1, 0.16))
	var gold := LairPlace.paint(Color(0.85, 0.62, 0.22), 0.3)
	for m: StandardMaterial3D in [skin, shell]:
		Arena.wear(m)
		m.uv1_world_triplanar = false
	LairPlace.part(self, LairPlace.ball(10), shell, Vector3(0, 0.72, 0.14), Vector3(-8, 0, 0), Vector3(1.05, 1.2, 0.8))
	LairPlace.part(self, LairPlace.ball(10), belly, Vector3(0, 0.66, -0.12), Vector3(-6, 0, 0), Vector3(0.78, 0.98, 0.55))
	for y in 4:
		LairPlace.part(self, LairPlace.box(), skin, Vector3(0, 0.4 + 0.17 * y, -0.385 + 0.02 * absf(y - 1.5)), Vector3.ZERO, Vector3(0.5 - 0.05 * absf(y - 1.5), 0.02, 0.02))
	for spot: Array in [[0.0, 0.0], [0.0, 48.0], [0.0, -48.0], [50.0, 22.0], [50.0, -26.0], [-50.0, 22.0], [-50.0, -26.0]]:  # the plates on his back
		var way := Basis.from_euler(Vector3(deg_to_rad(spot[1]), deg_to_rad(spot[0]), 0)) * Vector3.BACK
		var at := Vector3(0, 0.72, 0.14) + way * Vector3(0.525, 0.6, 0.4)
		var disc := LairPlace.part(self, LairPlace.cone(0.1, 0.17, 0.07, 6), plate, at)
		disc.basis = Basis(Quaternion(Vector3.UP, (way / Vector3(1.05, 1.2, 0.8)).normalized()))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(self, LairPlace.cone(0.15, 0.18, 0.26, 7), skin, Vector3(0.25 * side, 0.13, -0.05))
		LairPlace.part(self, LairPlace.ball(7), skin, Vector3(0.25 * side, 0.06, -0.17), Vector3.ZERO, Vector3(0.3, 0.13, 0.34))
		var arm := Node3D.new()
		arm.position = Vector3(0.4 * side, 0.92, -0.14)
		add_child(arm)
		_arms.append(arm)
		LairPlace.part(arm, LairPlace.cone(0.07, 0.1, 0.42, 7), skin, Vector3(0, -0.2, 0))
		LairPlace.part(arm, LairPlace.ball(7), skin, Vector3(0, -0.43, 0), Vector3.ZERO, Vector3(0.19, 0.2, 0.17))
	LairPlace.part(_arms[0], LairPlace.cone(0.03, 0.03, 0.26, 6), LairPlace.paint(Color(0.95, 0.94, 0.88), 0.2), Vector3(0, -0.52, -0.1), Vector3(70, 0, 0))  # chalk
	LairPlace.part(self, LairPlace.cone(0.11, 0.17, 0.4, 8), skin, Vector3(0, 1.28, -0.1), Vector3(-10, 0, 0))
	for y in 3:  # too much neck for one tortoise
		LairPlace.part(self, LairPlace.cone(0.15, 0.17, 0.04, 8), belly, Vector3(0, 1.2 + 0.09 * y, -0.085 - 0.015 * y), Vector3(-10, 0, 0))
	_head.position = Vector3(0, 1.52, -0.16)
	add_child(_head)
	LairPlace.part(_head, LairPlace.ball(10), skin, Vector3(0, 0.05, -0.04), Vector3.ZERO, Vector3(0.44, 0.42, 0.5))
	LairPlace.part(_head, LairPlace.cone(0.07, 0.16, 0.17, 8), belly, Vector3(0, -0.03, -0.31), Vector3(-80, 0, 0))
	LairPlace.part(_head, LairPlace.box(), LairPlace.paint(Color(0.2, 0.16, 0.1)), Vector3(0, -0.085, -0.3), Vector3.ZERO, Vector3(0.2, 0.012, 0.18))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(_head, LairPlace.ball(9), LairPlace.paint(Color(0.95, 0.93, 0.82), 0.2), Vector3(0.135 * side, 0.13, -0.2), Vector3.ZERO, Vector3.ONE * 0.2)
		_pupils.append(LairPlace.part(_head, LairPlace.ball(8), LairPlace.paint(Color(0.03, 0.03, 0.04)), Vector3(0.135 * side, 0.13, -0.275), Vector3.ZERO, Vector3(0.12, 0.13, 0.07)))
		LairPlace.part(_head, LairPlace.ball(9), skin, Vector3(0.135 * side, 0.18, -0.19), Vector3(18, 0, 0), Vector3(0.22, 0.14, 0.21))  # he has been awake for ninety years
		LairPlace.part(_head, LairPlace.box(), LairPlace.paint(Color(0.88, 0.86, 0.8)), Vector3(0.14 * side, 0.265, -0.24), Vector3(0, 0, -16 * side), Vector3(0.17, 0.04, 0.05))
		var rim := TorusMesh.new()
		rim.outer_radius = 0.1
		rim.inner_radius = 0.085
		LairPlace.part(_head, rim, gold, Vector3(0.1 * side, 0.02, -0.4), Vector3(78, 0, 0))
	LairPlace.part(_head, LairPlace.cone(0.2, 0.22, 0.12, 10), black, Vector3(0, 0.27, 0.0))
	LairPlace.part(_head, LairPlace.box(), black, Vector3(0, 0.345, 0.0), Vector3(0, 38, 0), Vector3(0.52, 0.03, 0.52))
	LairPlace.part(_head, LairPlace.cone(0.008, 0.008, 0.2, 4), gold, Vector3(0.33, 0.25, -0.04))
	LairPlace.part(_head, LairPlace.cone(0.02, 0.04, 0.1, 6), gold, Vector3(0.33, 0.12, -0.04))
	apple.position = Vector3(0, 0.36, 0)
	_head.add_child(apple)
	LairPlace.part(apple, LairPlace.ball(9), LairPlace.paint(Color(0.85, 0.12, 0.1), 0.35), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.24, 0.21, 0.24))
	LairPlace.part(apple, LairPlace.cone(0.01, 0.014, 0.08, 4), shell, Vector3(0, 0.23, 0), Vector3(0, 0, 12))
	LairPlace.part(apple, LairPlace.ball(6), LairPlace.paint(Color(0.3, 0.6, 0.2)), Vector3(0.05, 0.24, 0), Vector3(0, 0, 20), Vector3(0.1, 0.025, 0.06))


func nod() -> void:
	_nodding = 1.0


func shake() -> void:
	_shaking = 1.0


func clap() -> void:
	_clapping = 1.5
	_nodding = 1.0


## Somebody new, over there.
func call_over() -> void:
	_calling = 0.3


func _process(delta: float) -> void:
	_time += delta
	_nodding = maxf(0.0, _nodding - delta)
	_shaking = maxf(0.0, _shaking - delta)
	_clapping = maxf(0.0, _clapping - delta)
	_calling = maxf(0.0, _calling - delta)
	_head.position = Vector3(0, 1.52 + 0.02 * sin(_time * 0.8), -0.16 - 0.03 * sin(_time * 0.5))
	_head.rotation = Vector3(0.06 * sin(_time * 0.6) - 0.22 * absf(sin(_time * 7.0)) * minf(1.0, _nodding * 2.0), 0.2 * sin(_time * 0.37) + 0.4 * sin(_time * 9.0) * minf(1.0, _shaking * 2.0), 0.05 * sin(_time * 0.45))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var rest := Vector3(-0.35 - 0.05 * sin(_time * 1.1 + i), 0, 0.3 * side)
		if i == 0:  # the one with the chalk is always half way to the board
			rest = Vector3(-1.25 + 0.08 * sin(_time * 1.7), 0, 0)
		if _clapping > 0.0:
			rest = Vector3(-1.35, 0, -side * (0.25 + 0.25 * sin(_time * 16.0)))
		elif _calling > 0.0 and i == 1:
			rest = Vector3(-0.3, 0, 2.5 + 0.4 * sin(_time * 6.0))
		_arms[i].rotation = _arms[i].rotation.lerp(rest, minf(1.0, delta * 9.0))
	var blink := 0.1 if fposmod(_time, 4.3) < 0.14 else 1.0
	for pupil in _pupils:
		pupil.scale = Vector3(0.12, 0.13 * blink, 0.07)
