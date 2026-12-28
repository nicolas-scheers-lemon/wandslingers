class_name SnailLook
extends Node3D
## A racing snail in a wizard's hat. Faces -X, which is where the finish is.

const COLORS: Array[Color] = [Color(0.85, 0.28, 0.22), Color(0.3, 0.55, 0.95), Color(0.95, 0.75, 0.2), Color(0.55, 0.85, 0.35)]

var mood := 0  # 1: full of beans, -1: asleep
var pace := 0.0

var _foot: MeshInstance3D
var _shell := Node3D.new()
var _head := Node3D.new()
var _stalks: Array[Node3D] = []
var _time := randf() * 5.0
var _nth := 0


func _init(nth := 0) -> void:
	_nth = nth


func _ready() -> void:
	var color := COLORS[_nth]
	var skin := LairPlace.paint(Color(0.68, 0.58, 0.42))
	var shell := LairPlace.paint(color.darkened(0.15))
	var dark := LairPlace.paint(color.darkened(0.6))
	Arena.wear(shell)
	shell.uv1_world_triplanar = false
	shell.uv1_scale = Vector3.ONE * 3.0
	_foot = LairPlace.part(self, LairPlace.ball(9), skin, Vector3(0, 0.035, 0), Vector3.ZERO, Vector3(0.5, 0.09, 0.17))
	_shell.position = Vector3(0.06, 0.16, 0)
	add_child(_shell)
	LairPlace.part(_shell, LairPlace.ball(12), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.28, 0.28, 0.2))
	for side: float in [-1.0, 1.0]:  # it goes round and round
		for k in 22:
			var angle := k * 0.52
			var out := 0.112 - 0.0048 * k
			LairPlace.part(_shell, LairPlace.ball(5), dark, Vector3(cos(angle) * out, sin(angle) * out, side * (0.068 + 0.0016 * k)), Vector3.ZERO, Vector3(0.04, 0.04, 0.02))
	_head.position = Vector3(-0.22, 0.09, 0)
	add_child(_head)
	LairPlace.part(_head, LairPlace.ball(8), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.13, 0.14, 0.12))
	for side: float in [-1.0, 1.0]:
		var stalk := Node3D.new()
		stalk.position = Vector3(-0.03, 0.05, 0.03 * side)
		_head.add_child(stalk)
		_stalks.append(stalk)
		LairPlace.part(stalk, LairPlace.cone(0.008, 0.012, 0.11, 5), skin, Vector3(0, 0.05, 0))
		LairPlace.part(stalk, LairPlace.ball(7), LairPlace.paint(Color(0.96, 0.94, 0.86), 0.25), Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE * 0.062)
		LairPlace.part(stalk, LairPlace.ball(6), LairPlace.paint(Color(0.03, 0.02, 0.04)), Vector3(-0.017, 0.122, 0.013 * side), Vector3.ZERO, Vector3.ONE * 0.04)
	var hat := LairPlace.paint(color)
	LairPlace.part(_shell, LairPlace.cone(0.13, 0.13, 0.012, 10), hat, Vector3(-0.015, 0.14, 0), Vector3(0, 0, 9))
	LairPlace.part(_shell, LairPlace.cone(0.03, 0.08, 0.13, 8), hat, Vector3(-0.02, 0.2, 0), Vector3(0, 0, 9))
	LairPlace.part(_shell, LairPlace.cone(0.0, 0.032, 0.09, 6), hat, Vector3(0.0, 0.29, 0), Vector3(0, 0, -28))
	LairPlace.part(_shell, LairPlace.cone(0.083, 0.086, 0.025, 8), LairPlace.paint(Color(0.95, 0.85, 0.5), 0.4), Vector3(-0.018, 0.16, 0), Vector3(0, 0, 9))


func _process(delta: float) -> void:
	_time += delta * (1.0 + 2.5 * maxf(0.0, mood))
	var ripple := sin(_time * 7.0) * minf(1.0, pace * 3.0)
	_foot.scale = Vector3(0.5 + 0.07 * ripple, 0.09 - 0.012 * ripple, 0.17)
	_head.position.x = move_toward(_head.position.x, -0.16 if mood < 0 else -0.24 - 0.03 * ripple, delta * 0.3)
	_shell.rotation.z = 0.05 * sin(_time * 3.5) + (0.12 * sin(_time * 1.6) if mood < 0 else 0.0)
	for i in 2:
		var droop := 1.3 if mood < 0 else 0.25 + 0.12 * sin(_time * 1.7 + i * 2.0) - (0.7 if mood > 0 else 0.0)
		_stalks[i].rotation = Vector3((0.35 if i else -0.35), 0, lerp_angle(_stalks[i].rotation.z, droop, minf(1.0, delta * 5.0)))
