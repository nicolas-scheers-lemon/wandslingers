class_name HenLook
extends Node3D
## A chicken that knows one spell. Faces -Z, feet at the origin.

const BREEDS: Array[Dictionary] = [
	{"spell": "fireball", "color": Color(0.72, 0.2, 0.1), "tail": Color(1.0, 0.5, 0.12)},
	{"spell": "ice", "color": Color(0.68, 0.82, 0.92), "tail": Color(0.4, 0.7, 1.0)},
	{"spell": "lightning", "color": Color(0.85, 0.68, 0.18), "tail": Color(1.0, 0.95, 0.5)},
	{"spell": "blink", "color": Color(0.36, 0.2, 0.52), "tail": Color(0.8, 0.45, 1.0)},
	{"spell": "boulder", "color": Color(0.36, 0.25, 0.17), "tail": Color(0.62, 0.55, 0.45)},
	{"spell": "whirlwind", "color": Color(0.8, 0.8, 0.72), "tail": Color(0.55, 0.9, 0.7)}]

var breed := 0
var speed := 0.0  # how fast it is walking; whoever moves it says so

var _body := Node3D.new()
var _neck := Node3D.new()
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tail := Node3D.new()
var _time := 0.0
var _flap := 0.0
var _peck := 0.0
var _hurt := 0.0
var _crow := 0.0
var _out := false
var _ice: MeshInstance3D
var _frozen := 0.0
var _seed := randf() * 9.0


func _init(breed_ := 0, size := 1.0) -> void:
	breed = breed_
	scale = Vector3.ONE * size


func _ready() -> void:
	var data := BREEDS[breed]
	var down := LairPlace.paint(data.color)
	Arena.wear(down)
	down.uv1_world_triplanar = false
	down.uv1_scale = Vector3.ONE * 2.0
	var plume := LairPlace.paint(data.tail, 0.25)
	var red := LairPlace.paint(Color(0.85, 0.12, 0.14), 0.1)
	var horn := LairPlace.paint(Color(0.95, 0.65, 0.2))
	_body.position.y = 0.3
	add_child(_body)
	LairPlace.part(_body, LairPlace.ball(9), down, Vector3(0, 0.1, 0.02), Vector3(-14, 0, 0), Vector3(0.36, 0.36, 0.5))
	LairPlace.part(_body, LairPlace.ball(8), down, Vector3(0, 0.14, -0.13), Vector3.ZERO, Vector3(0.28, 0.32, 0.3))
	_tail.position = Vector3(0, 0.2, 0.2)
	_body.add_child(_tail)
	for i in 5:
		LairPlace.part(_tail, LairPlace.cone(0.0, 0.05, 0.36, 4), plume if i % 2 == 0 else down, Vector3((i - 2) * 0.035, 0.13 - 0.015 * absf(i - 2), 0.08), Vector3(38, 0, -(i - 2) * 17), Vector3(1, 1, 0.5))
	_neck.position = Vector3(0, 0.2, -0.18)
	_body.add_child(_neck)
	LairPlace.part(_neck, LairPlace.cone(0.07, 0.12, 0.26, 7), down, Vector3(0, 0.1, -0.02), Vector3(-12, 0, 0))
	LairPlace.part(_neck, LairPlace.ball(8), down, Vector3(0, 0.25, -0.05), Vector3.ZERO, Vector3(0.19, 0.19, 0.2))
	LairPlace.part(_neck, LairPlace.cone(0.0, 0.04, 0.11, 5), horn, Vector3(0, 0.24, -0.18), Vector3(-90, 0, 0))
	LairPlace.part(_neck, LairPlace.ball(6), red, Vector3(0, 0.17, -0.14), Vector3.ZERO, Vector3(0.05, 0.1, 0.04))
	for i in 3:
		LairPlace.part(_neck, LairPlace.ball(6), red, Vector3(0, 0.35 - 0.015 * absf(i - 1), -0.1 + i * 0.05), Vector3.ZERO, Vector3(0.03, 0.09, 0.07))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(_neck, LairPlace.ball(8), LairPlace.paint(Color(0.95, 0.93, 0.85), 0.2), Vector3(0.075 * side, 0.27, -0.09), Vector3.ZERO, Vector3(0.09, 0.1, 0.07))
		LairPlace.part(_neck, LairPlace.ball(6), LairPlace.paint(Color(0.03, 0.02, 0.04)), Vector3(0.095 * side, 0.265, -0.115), Vector3.ZERO, Vector3(0.045, 0.055, 0.04))
		var wing := Node3D.new()
		wing.position = Vector3(0.17 * side, 0.18, -0.02)
		_body.add_child(wing)
		_wings.append(wing)
		for i in 3:
			LairPlace.part(wing, LairPlace.ball(7), down if i < 2 else plume, Vector3(0.015 * side, -0.06 - 0.025 * i, 0.04 + i * 0.06), Vector3(20, 0, 0), Vector3(0.06, 0.2 - 0.03 * i, 0.2))
		var leg := Node3D.new()
		leg.position = Vector3(0.09 * side, 0.27, 0.0)
		add_child(leg)
		_legs.append(leg)
		LairPlace.part(leg, LairPlace.cone(0.014, 0.018, 0.26, 5), horn, Vector3(0, -0.13, 0))
		for k in 3:
			LairPlace.part(leg, LairPlace.cone(0.0, 0.014, 0.12, 4), horn, Vector3((k - 1) * 0.035, -0.255, -0.05), Vector3(-90, 0, (k - 1) * -32))
	_ice = LairPlace.part(self, LairPlace.cone(0.24, 0.34, 0.85, 6), LairPlace.paint(Color(0.6, 0.85, 1.0, 0.45), 0.5), Vector3(0, 0.4, 0))
	(_ice.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice.visible = false


func cast() -> void:
	_flap = 0.5
	_peck = 0.35


func hurt() -> void:
	_hurt = 0.45


func freeze(long: float) -> void:
	_frozen = long


func faint() -> void:
	_out = true


func crow() -> void:
	_crow = 2.2


func _process(delta: float) -> void:
	_ice.visible = _frozen > 0.0
	if _frozen > 0.0:
		_frozen -= delta
		return
	_time += delta * (1.0 + speed * 3.2)
	_flap = maxf(0.0, _flap - delta)
	_peck = maxf(0.0, _peck - delta)
	_hurt = maxf(0.0, _hurt - delta)
	_crow = maxf(0.0, _crow - delta)
	var walk := clampf(speed * 1.6, 0.0, 1.0)
	var gait := (_time + _seed) * 4.0
	for i in 2:
		_legs[i].rotation.x = sin(gait + PI * i) * 0.75 * walk
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = side * (0.1 + absf(sin(_time * 26.0)) * 1.2 * minf(1.0, _flap * 4.0 + _hurt * 3.0 + _crow * 0.5))
	# The head stays where it was, and then catches up
	_neck.position.z = -0.18 - 0.07 * walk * (absf(fposmod(gait / PI, 1.0) * 2.0 - 1.0) - 0.5)
	_neck.rotation.x = -1.1 * smoothstep(0.0, 0.2, _peck) + 0.35 * minf(1.0, _crow) - 0.12 * maxf(0.0, sin(_time * 0.7 + _seed) - 0.8) * 5.0
	_neck.rotation.y = 0.5 * sin(floorf(_time * 1.1 + _seed) * 2.4) * (1.0 - walk)
	_body.position.y = 0.3 + 0.02 * sin(gait * 2.0) * walk
	_body.rotation.z = 0.09 * sin(gait) * walk + sin(_time * 40.0) * 0.2 * minf(1.0, _hurt * 3.0)
	_tail.rotation.x = 0.1 * sin(_time * 2.0 + _seed)
	rotation.z = move_toward(rotation.z, PI * 0.5 if _out else 0.0, delta * 6.0)
	position.y = move_toward(position.y, 0.1 if _out else 0.0, delta) if _out else position.y
