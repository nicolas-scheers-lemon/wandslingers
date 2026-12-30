class_name SerpentLook
extends Node3D
## What lives far out. A neck as long as a mast, a lamp on its forehead, and somebody's boot between its teeth. The
## neck is hung between where it comes out of the water and wherever its head is; whoever moves it sets those two.

const JOINTS := 15

var foot := Vector3.ZERO  # where it comes out of the water
var head_at := Vector3(0, -6, 0)
var watches := Vector3.ZERO
var bite := 0.0  # how far its mouth is open
var pain := 0.0
var lies := false

var _head := Node3D.new()
var _jaw := Node3D.new()
var _joints: Array[Node3D] = []
var _lure := Node3D.new()
var _lamp := OmniLight3D.new()
var _skin: StandardMaterial3D
var _belly: StandardMaterial3D
var _time := 0.0
var _body := StaticBody3D.new()
var _lids: Array[Node3D] = []


func _ready() -> void:
	_skin = LairPlace.paint(Color(0.13, 0.27, 0.3))
	_belly = LairPlace.paint(Color(0.5, 0.56, 0.46))
	for m: StandardMaterial3D in [_skin, _belly]:
		Arena.wear(m)
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 2.0
	var fin := LairPlace.paint(Color(0.5, 0.16, 0.24))
	var glow := LairPlace.paint(Color(0.3, 1.0, 0.8), 1.6)
	var tooth := LairPlace.paint(Color(0.88, 0.84, 0.66))
	for i in JOINTS:
		var thick := lerpf(2.5, 1.25, pow(i / float(JOINTS - 1), 0.7))
		var joint := Node3D.new()
		add_child(joint)
		_joints.append(joint)
		# Each piece ends as wide as the next one starts, so it is one long neck however it bends
		var below := lerpf(2.5, 1.25, pow(maxf(i - 0.5, 0.0) / (JOINTS - 1), 0.7)) / 2.0
		var above := lerpf(2.5, 1.25, pow(minf(i + 0.5, JOINTS - 1.0) / (JOINTS - 1), 0.7)) / 2.0
		LairPlace.part(joint, Hull.limb(Vector3(0, -0.56, 0), Vector3(0, 0.56, 0), [below, above], 16, true), _skin, Vector3.ZERO)
		LairPlace.part(joint, Hull.limb(Vector3(0, -0.56, 0), Vector3(0, 0.56, 0), [below * 0.72, above * 0.72], 12, true), _belly, Vector3(0, 0, -thick * 0.17))
		LairPlace.part(joint, LairPlace.cone(0.0, 0.34, 1.0, 4), fin, Vector3(0, 0.1, thick * 0.62), Vector3(62, 0, 0), Vector3(0.35, 1.0 + 0.4 * sin(i * 1.3), 1.0))
		for side: float in [-1.0, 1.0]:  # little lights along its sides
			LairPlace.part(joint, LairPlace.ball(6), glow, Vector3(thick * 0.47 * side, 0.1, -0.1), Vector3.ZERO, Vector3.ONE * 0.17)
	add_child(_head)
	LairPlace.part(_head, LairPlace.ball(12), _skin, Vector3(0, 0.25, 0.1), Vector3.ZERO, Vector3(2.3, 1.7, 2.3))
	LairPlace.part(_head, LairPlace.ball(10), _skin, Vector3(0, 0.12, -1.05), Vector3(6, 0, 0), Vector3(1.7, 0.95, 2.1))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(_head, LairPlace.ball(7), LairPlace.paint(Color(0.05, 0.07, 0.08)), Vector3(0.28 * side, 0.45, -1.9), Vector3.ZERO, Vector3(0.18, 0.14, 0.2))
		var eye := Node3D.new()
		eye.position = Vector3(0.78 * side, 0.78, -0.55)
		_head.add_child(eye)
		LairPlace.part(eye, LairPlace.ball(10), _skin, Vector3(0, -0.04, 0.12), Vector3.ZERO, Vector3.ONE * 0.92)
		LairPlace.part(eye, LairPlace.ball(10), LairPlace.paint(Color(1.0, 0.92, 0.6), 0.7), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.78)
		LairPlace.part(eye, LairPlace.ball(9), LairPlace.paint(Color(0.02, 0.03, 0.04)), Vector3(-0.04 * side, 0.0, -0.22), Vector3.ZERO, Vector3(0.44, 0.48, 0.4))
		var lid := LairPlace.part(eye, LairPlace.ball(10), _skin, Vector3(0, 0.2, 0.02), Vector3(-18, 0, -14 * side), Vector3(0.9, 0.62, 0.92))
		_lids.append(lid)
		for k in 3:  # frills
			LairPlace.part(_head, LairPlace.cone(0.0, 0.3, 1.5, 4), fin, Vector3(1.15 * side, 0.3 - 0.35 * k, 0.75), Vector3(66, 0, (-52 - 22 * k) * side), Vector3(0.3, 1, 1))
	for k in 7:
		var angle := lerpf(-1.25, 1.25, k / 6.0)
		LairPlace.part(_head, LairPlace.cone(0.0, 0.1, 0.42 + 0.14 * (k % 2), 5), tooth, Vector3(sin(angle) * 0.72, -0.28, -1.15 - cos(angle) * 0.85), Vector3(180, 0, 0))
	_jaw.position = Vector3(0, -0.22, 0.2)
	_head.add_child(_jaw)
	LairPlace.part(_jaw, LairPlace.ball(10), _belly, Vector3(0, -0.14, -1.1), Vector3.ZERO, Vector3(1.55, 0.55, 2.3))
	LairPlace.part(_jaw, LairPlace.ball(8), LairPlace.paint(Color(0.55, 0.12, 0.2)), Vector3(0, 0.04, -1.1), Vector3.ZERO, Vector3(1.2, 0.36, 1.9))
	for k in 6:
		var angle := lerpf(-1.1, 1.1, k / 5.0)
		LairPlace.part(_jaw, LairPlace.cone(0.0, 0.09, 0.4, 5), tooth, Vector3(sin(angle) * 0.66, 0.14, -1.25 - cos(angle) * 0.85))
	_boot(_jaw, Vector3(0.52, 0.28, -1.65))
	_lure.position = Vector3(0, 1.0, -0.4)
	_head.add_child(_lure)
	for k in 5:
		LairPlace.part(_lure, LairPlace.cone(0.05, 0.06, 0.5, 5), _skin, Vector3(0, 0.2 + 0.36 * k - 0.05 * k * k, -0.1 * k * k * 0.42), Vector3(-10 - 17 * k, 0, 0))
	LairPlace.part(_lure, LairPlace.ball(8), LairPlace.paint(Color(0.45, 1.0, 0.8), 3.2), Vector3(0, 0.72, -1.15), Vector3.ZERO, Vector3.ONE * 0.44)
	_lamp.position = Vector3(0, 0.6, -1.5)
	_lamp.light_color = Color(0.4, 1.0, 0.8)
	_lamp.light_energy = 5.0
	_lamp.omni_range = 11.0
	_lure.add_child(_lamp)
	var ball := CollisionShape3D.new()
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 1.15
	ball.position = Vector3(0, 0.1, -0.4)
	_body.collision_mask = 0
	_body.add_child(ball)
	add_child(_body)


static func _boot(to: Node3D, where: Vector3, size := 1.0) -> Node3D:
	var boot := Node3D.new()
	boot.position = where
	boot.scale = Vector3.ONE * size
	to.add_child(boot)
	var leather := LairPlace.paint(Color(0.36, 0.2, 0.1))
	Arena.wear(leather)
	leather.uv1_world_triplanar = false
	LairPlace.part(boot, LairPlace.cone(0.13, 0.11, 0.36, 8), leather, Vector3(0, 0.2, 0.06))
	LairPlace.part(boot, LairPlace.ball(8), leather, Vector3(0, 0.04, -0.08), Vector3.ZERO, Vector3(0.22, 0.19, 0.42))
	LairPlace.part(boot, LairPlace.box(), LairPlace.paint(Color(0.12, 0.08, 0.07)), Vector3(0, -0.05, -0.05), Vector3.ZERO, Vector3(0.21, 0.05, 0.42))
	LairPlace.part(boot, LairPlace.cone(0.145, 0.14, 0.06, 8), LairPlace.paint(Color(0.55, 0.36, 0.2)), Vector3(0, 0.37, 0.06))
	return boot


## Where a shot can hurt it.
func heart() -> Vector3:
	return _head.global_transform * Vector3(0, 0.1, -0.4)


func _process(delta: float) -> void:
	_time += delta
	pain = maxf(0.0, pain - delta * 2.4)
	var over := foot.lerp(head_at, 0.3) + Vector3.UP * (3.5 + maxf(0.0, head_at.y) * 0.75)
	if lies:
		over = foot.lerp(head_at, 0.25) + Vector3.UP * 6.0
	var shake := Vector3(sin(_time * 47.0), 0, cos(_time * 41.0)) * 0.25 * pain
	var low := foot + Vector3.DOWN * 2.5
	for i in JOINTS:
		var t := i / float(JOINTS - 1)
		var at := low.lerp(over, t).lerp(over.lerp(head_at, t), t)
		var next := low.lerp(over, t + 0.02).lerp(over.lerp(head_at, t + 0.02), t + 0.02)
		var up := (next - at).normalized()
		var side := up.cross(head_at - foot + Vector3(0.01, 0, 0)).normalized()
		at += side * sin(_time * 1.7 - i * 0.55) * 0.32 * sin(t * PI)
		_joints[i].position = at + shake
		_joints[i].basis = Basis(side, up, side.cross(up)).orthonormalized().scaled_local(Vector3(1, maxf(0.25, at.distance_to(next) * 50.0 / (JOINTS - 1) * 0.95), 1))
	_head.position = head_at + shake
	var to := watches - head_at
	if to.length() > 0.5:
		var wanted := Basis.looking_at(to.normalized() * Vector3(1, 0.0 if lies else 0.75, 1) + Vector3(0, 0.0, 0.001))
		_head.basis = _head.basis.orthonormalized().slerp(wanted, minf(1.0, delta * 5.0))
	_body.transform = _head.transform
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -0.12 - 0.75 * bite - 0.3 * pain, minf(1.0, delta * 12.0))
	_lure.rotation = Vector3(0.14 * sin(_time * 1.9), 0, 0.2 * sin(_time * 1.3))
	_lamp.light_energy = 5.0 + 1.5 * sin(_time * 2.2)
	for lid in _lids:
		lid.position.y = lerpf(lid.position.y, 0.02 if lies or pain > 0.3 else 0.24, minf(1.0, delta * 6.0))
