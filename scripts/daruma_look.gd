class_name DarumaLook
extends PestLook
## A papier-mache doll of a tonne, red as the day it was made. One eye was painted when somebody made a wish; the other
## is still waiting. Feet at the origin, facing -Z; it turns round its own middle.

const HIGH := 1.22  # of its middle

var level := 0
var _ball_: Node3D  # all that rolls
var _speed := 0.0
var _cracks: Array[MeshInstance3D] = []
var _stars: Node3D
var _skin: ShaderMaterial
var _glow: Array[StandardMaterial3D] = []


func _init(what: String, luck: int) -> void:
	kind = what
	_luck.seed = luck
	add_child(_body)
	_skin = _hide(Color(0.78, 0.07, 0.05), 2)
	var gold := _plain(Color(0.98, 0.7, 0.2), 0.45)
	var cream := _plain(Color(0.95, 0.84, 0.66), 0.12)
	var ink := _plain(Color(0.04, 0.03, 0.04))
	_ball_ = _pivot(_body, Vector3(0, HIGH, 0))
	_part(_ball_, _round(), _skin, Vector3(0, 0, 0), Vector3.ZERO, Vector3(2.55, 2.44, 2.44))
	_part(_ball_, _cone(0.62, 0.7, 0.16, 14), gold, Vector3(0, -1.13, 0))  # what always pulls it upright
	_part(_ball_, _round(), cream, Vector3(0, 0.3, -0.62), Vector3.ZERO, Vector3(1.62, 1.36, 1.3))
	for side: float in [-1.0, 1.0]:
		_part(_ball_, _ball(), _plain(Color(0.98, 0.97, 0.92), 0.35), Vector3(0.36 * side, 0.36, -1.17), Vector3(0, -16 * side, 0), Vector3(0.52, 0.5, 0.2))
		_eyes.append(_part(_ball_, _ball(), _plain(Color(0.03, 0.02, 0.02)), Vector3(0.35 * side, 0.34, -1.27), Vector3.ZERO, Vector3(0.27, 0.28, 0.08) if side < 0.0 else Vector3(0.07, 0.07, 0.05)))
		for i in 3:  # brows like two cranes
			_part(_ball_, _cone(0.03, 0.12, 0.5, 5), ink, Vector3((0.2 + 0.24 * i) * side, 0.72 + 0.1 * sin(i * 1.6), -1.12 + 0.13 * i), Vector3(0, 24 * side * i, (62 - 34 * i) * side), Vector3(1, 1, 0.6))
		for i in 4:  # a beard like a turtle
			_part(_ball_, _cone(0.1, 0.02, 0.52, 5), ink, Vector3((0.16 + 0.17 * i) * side, -0.2 - 0.05 * i, -sqrt(1.46 - pow(0.16 + 0.17 * i, 2.0)) - 0.03), Vector3(12, -14 * i * side, (18 + 14 * i) * side), Vector3(1.2, 1, 0.8))
		for i in 5:  # a swirl on each flank
			var turn := 0.7 + i * 1.05
			_part(_ball_, _cone(0.05, 0.05, 0.46, 5), gold, Vector3(1.13 * side, -0.1 + cos(turn) * 0.42, 0.18 + sin(turn) * 0.42), Vector3(90 - rad_to_deg(turn), 0, 0))
	_part(_ball_, _ball(), cream, Vector3(0, 0.2, -1.27), Vector3.ZERO, Vector3(0.24, 0.24, 0.2))
	_part(_ball_, BoxMesh.new(), _plain(Color(0.5, 0.05, 0.05)), Vector3(0, -0.13, -1.24), Vector3.ZERO, Vector3(0.44, 0.08, 0.08))
	for line: Array in [[0, -0.62, 0.0, 0.5], [0, -0.45, 90.0, 0.42], [-0.14, -0.78, 32.0, 0.3], [0.14, -0.78, -32.0, 0.3]]:  # luck, in gold
		_part(_ball_, BoxMesh.new(), gold, Vector3(line[0], line[1], -1.02 + 0.32 * maxf(0.0, -line[1] - 0.45)), Vector3(-28, 0, line[2]), Vector3(0.08, line[3], 0.08))
	for i in 12:
		var way := Vector3(_luck.randf_range(-1, 1), _luck.randf_range(-0.7, 0.9), _luck.randf_range(-1, 1)).normalized()
		var crack := _part(_ball_, BoxMesh.new(), _plain(Color(1.0, 0.5, 0.12), 1.8), way * 1.2, Vector3.ZERO, Vector3(0.05, _luck.randf_range(0.4, 0.9), 0.1))
		crack.basis = Basis.looking_at(way, Vector3(0.3, 1, 0.2).normalized()) * Basis(Vector3.BACK, _luck.randf() * TAU) * Basis.from_scale(crack.scale)
		crack.hide()
		_cracks.append(crack)
	_stars = _pivot(_body, Vector3(0, 2.75, 0))
	for i in 4:
		_part(_stars, _cone(0.0, 0.16, 0.2, 5), _plain(Color(1.0, 0.85, 0.3), 1.6), Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0)) * 0.85)
	_stars.hide()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.35, 0.15)
	_light.light_energy = 1.6
	_light.omni_range = 5.5
	_light.position = Vector3(0, 2.0, -1.9)
	_body.add_child(_light)


static func _round() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 16
	m.rings = 9
	return m


func act(what: String) -> void:
	if what == "roll" or what == "rev":
		_ball_.rotation = Vector3(fposmod(_ball_.rotation.x, TAU), 0, 0)
	super(what)


func move(delta: float, speed: float) -> void:
	_since += delta
	_flinch = maxf(0.0, _flinch - delta * 4.0)
	_speed = lerpf(_speed, speed, minf(1.0, delta * 8.0))
	var quick := 1.0 - exp(-delta * 11.0)
	var now := Time.get_ticks_msec() / 1000.0
	var lean := Vector3.ZERO  # of the whole doll, round its middle
	var high := 0.0
	var squash := 0.0
	var free := true
	match doing:
		"rev":  # the wheel turns, but it does not go yet
			_ball_.rotation.x -= delta * (6.0 + 30.0 * minf(1.0, _since))
			_ball_.rotation.z = randf_range(-0.04, 0.04)
			squash = 0.07 * minf(1.0, _since * 2.0)
			free = false
		"roll":
			_ball_.rotation.x -= delta * maxf(_speed, 5.0) / HIGH
			high = 0.06 * absf(sin(_since * 17.0))
			free = false
		"tipped":  # rocks on its back, and cannot get up yet
			var fade := exp(-_since * 0.5)
			lean = Vector3(1.5 + 0.35 * sin(_since * 4.2) * fade, 0.0, 0.3 * sin(_since * 3.1) * fade)
			high = 0.5 * exp(-_since * 7.0)
		"rise":
			lean = Vector3(1.5 * (1.0 - smoothstep(0.1, 0.62, _since)) - 0.3 * sin(minf(1.0, _since / 0.8) * PI), 0, 0)
			quick = 1.0 - exp(-delta * 25.0)
		"squat":
			squash = 0.26 * smoothstep(0.0, 0.3, _since)
			lean.x = -0.15
		"hop":
			squash = -0.14
			lean.x = 0.25 * sin(_since * 7.0)
		"land":
			squash = 0.3 * exp(-_since * 9.0) * cos(_since * 22.0)
		"chant":  # to and fro, as in a temple
			lean = Vector3(0.0, 0.5 * sin(_since * 5.0), 0.34 * sin(_since * 5.0))
		_:  # it cannot walk, so it wobbles from side to side
			_phase += delta * (0.5 + speed * 0.42)
			var side := sin(_phase * TAU)
			lean = Vector3(-0.07 - 0.03 * _speed, 0.28 * side, 0.2 * side + 0.02 * sin(now * 2.0))
			high = 0.1 * absf(side) * minf(1.0, _speed)
	if free:
		var turn := _ball_.rotation
		_ball_.rotation = Vector3(lerp_angle(turn.x, lean.x, quick), lerp_angle(turn.y, lean.y, quick), lerp_angle(turn.z, lean.z, quick))
	squash += 0.06 * _flinch
	_body.scale = _body.scale.lerp(Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6), 1.0 - exp(-delta * 24.0))
	_body.position.y = lerpf(_body.position.y, high, minf(1.0, delta * 20.0))
	_stars.visible = doing == "tipped"
	_stars.rotation.y = now * 3.0
	var heat := 0.15 * level + (0.5 if doing in ["rev", "rise"] else 0.0)
	_light.light_color = Color(1.0, 0.8, 0.35) if doing == "tipped" else Color(1.0, 0.4 - 0.08 * level, 0.15)
	_light.light_energy = lerpf(_light.light_energy, 1.6 + 1.6 * heat, quick)
	for eye in _eyes:  # the more often it had to get up, the redder they are
		var paint := eye.material_override as StandardMaterial3D
		paint.albedo_color = Color(0.03, 0.02, 0.02).lerp(Color(1.0, 0.12, 0.03), minf(1.0, level * 0.4))
		paint.emission_enabled = level > 0
		paint.emission = Color(1.0, 0.12, 0.03)
		paint.emission_energy_multiplier = 0.7 * level
	for i in _cracks.size():
		_cracks[i].visible = hurt * _cracks.size() > i + 0.5
