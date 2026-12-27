class_name PestLook
extends Node3D
## What the pests of the Night Shift look like and how they move: imps, armoured pumpkins and ghosts. Feet at the
## origin, facing -Z. What they are up to is in pest.gd.

const SKIN := Color(0.52, 0.2, 0.3)
const ORANGE := Color(0.86, 0.4, 0.1)
const SHEET := Color(0.78, 0.8, 0.86)

var kind := ""
var doing := ""
var solid := true  # a ghost is, while it attacks
var hurt := 0.0  # from 0, fresh, to 1

var _since := 0.0
var _phase := 0.0
var _flinch := 0.0
var _seen := 1.0  # how solid it looks now
var _body := Node3D.new()
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _sack: Node3D
var _plates: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _luck := RandomNumberGenerator.new()


func _init(what: String, luck: int) -> void:
	kind = what
	_luck.seed = luck
	add_child(_body)
	match kind:
		"imp": _build_imp()
		"pumpkin": _build_pumpkin()
		"ghost": _build_ghost()


func act(what: String) -> void:
	doing = what
	_since = 0.0


func flinch() -> void:
	_flinch = 1.0


## The coins it got away with, for now.
func carry(coins: int) -> void:
	if _sack:
		_sack.visible = coins > 0


## speed in metres a second, for the legs.
func move(delta: float, speed: float) -> void:
	_since += delta
	_flinch = maxf(0.0, _flinch - delta * 4.0)
	match kind:
		"imp": _move_imp(delta, speed)
		"pumpkin": _move_pumpkin(delta, speed)
		"ghost": _move_ghost(delta)
	_body.scale = Vector3(1.0 + 0.25 * _flinch, 1.0 - 0.25 * _flinch, 1.0 + 0.25 * _flinch)


func _move_imp(delta: float, speed: float) -> void:
	_phase += delta * speed * 3.2
	var moving := clampf(speed / 2.0, 0.0, 1.0)
	_body.position.y = absf(sin(_phase)) * 0.12 * moving
	_body.rotation.z = sin(_phase) * 0.16 * moving
	_body.rotation.x = -0.3 * moving
	for i in 2:
		var side := 1.0 if i else -1.0
		_legs[i].rotation.x = sin(_phase + PI * i) * 0.95 * moving
		var reach := 1.5 + 0.3 * sin(_since * 14.0 + i)  # grabby hands, out in front
		if doing == "flee":
			reach = 2.7 + 0.35 * sin(_since * 18.0 + i * 2.0)
		elif doing == "scratch":
			reach = 1.5 + 0.8 * sin(_since * 15.0 + PI * i)
		elif doing == "gloat":
			reach = 2.8
		_arms[i].rotation = Vector3(reach, 0, side * (0.5 if doing in ["flee", "gloat"] else 0.15))
	if doing == "gloat":
		_body.position.y = absf(sin(_since * 7.0)) * 0.4
		_body.rotation.y = _since * 5.0
	for i in _tail.size():
		_tail[i].rotation.y = sin(Time.get_ticks_msec() / 160.0 - i * 0.8) * 0.35


func _move_pumpkin(delta: float, speed: float) -> void:
	_phase += delta * maxf(speed, 0.0) * 2.1
	var moving := clampf(speed / 0.8, 0.0, 1.0)
	var rise := 0.0
	var lean := 0.0
	if doing == "slam":  # back, up, and down on its face
		var part := clampf(_since / 0.55, 0.0, 1.0)
		rise = 0.55 * sin(part * PI)
		lean = 0.5 * sin(part * PI * 0.8) if part < 0.6 else lerpf(0.4, -0.45, (part - 0.6) / 0.4)
		if part >= 1.0:
			lean = lerpf(-0.45, 0.0, clampf(_since * 2.0 - 1.1, 0.0, 1.0))
	elif doing == "gloat":
		rise = absf(sin(_since * 5.0)) * 0.3
	_body.position.y = rise + absf(sin(_phase)) * 0.07 * moving
	_body.rotation = Vector3(lean, 0, sin(_phase) * 0.13 * moving)
	for i in 2:
		_legs[i].rotation.x = sin(_phase + PI * i) * 0.7 * moving
	for i in _plates.size():
		_plates[i].visible = hurt < 0.5 * (i + 1.0) / _plates.size()  # bare at half its health
	for eye in _eyes:
		(eye.material_override as StandardMaterial3D).emission_energy_multiplier = 0.9 + 0.25 * sin(Time.get_ticks_msec() / 220.0) + hurt * 0.9


func _move_ghost(delta: float) -> void:
	_seen = move_toward(_seen, 1.0 if solid else 0.0, delta * 3.2)
	var beat := Time.get_ticks_msec() / 1000.0
	_body.position.y = 0.45 + 0.13 * sin(beat * 2.1 + _phase)
	var back := 0.0
	var arms := 0.7 + 0.15 * sin(beat * 3.0)
	match doing:
		"wind":
			back = 0.45
			arms = 2.7
		"dash":
			back = -0.75
			arms = 1.7
		"tired":
			back = -0.3 + 0.08 * sin(_since * 9.0)
			arms = 0.15
			_body.position.y -= 0.3
		"gloat":
			_body.rotation.y = _since * 4.0
			arms = 2.4
	_body.rotation.x = lerpf(_body.rotation.x, back, minf(1.0, delta * 9.0))
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arms, minf(1.0, delta * 9.0))
	for i in _tail.size():
		_tail[i].rotation.x = 0.16 * sin(beat * 4.0 + i * 1.3) + (0.5 if doing == "dash" else 0.0)
	for part: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		part.transparency = 0.0 if part in _eyes else 0.8 * (1.0 - _seen)
	for eye in _eyes:
		var ink: StandardMaterial3D = eye.material_override
		ink.albedo_color = Color(0.03, 0.02, 0.05).lerp(Color(1.0, 0.2, 0.1), _seen)
		ink.emission = Color(0.55, 0.75, 1.0).lerp(Color(1.0, 0.15, 0.08), _seen)
		ink.emission_energy_multiplier = 0.7 + 2.0 * _seen
	_light.light_energy = 0.25 + 1.6 * _seen
	_light.light_color = Color(0.6, 0.75, 1.0).lerp(Color(1.0, 0.3, 0.2), _seen)


# --- Building ---

## All belly, ears and fingers.
func _build_imp() -> void:
	var skin := _hide(SKIN.lerp(Color(0.3, 0.2, 0.42), _luck.randf()), 1)
	var belly := _hide(Color(0.72, 0.42, 0.38), 1)
	var horn := _plain(Color(0.8, 0.72, 0.55))
	_part(_body, _ball(), skin, Vector3(0, 0.38, 0), Vector3.ZERO, Vector3(0.46, 0.42, 0.42))
	_part(_body, _ball(), belly, Vector3(0, 0.35, -0.07), Vector3.ZERO, Vector3(0.36, 0.33, 0.34))
	_part(_body, _cone(0.24, 0.25, 0.13), _hide(Color(0.3, 0.2, 0.13), 3), Vector3(0, 0.24, 0))  # a loincloth
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.12 * side, 0.24, 0))
		_part(hip, _cone(0.06, 0.05, 0.2, 6), skin, Vector3(0, -0.09, 0))
		_part(hip, _ball(), skin, Vector3(0, -0.2, -0.06), Vector3.ZERO, Vector3(0.12, 0.08, 0.24))
		_legs.append(hip)
	_head = _pivot(_body, Vector3(0, 0.68, -0.05))
	_part(_head, _ball(), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.44, 0.36, 0.38))
	_part(_head, _cone(0.0, 0.055, 0.24, 6), skin, Vector3(0, -0.02, -0.26), Vector3(-82, 0, 0))  # a nose
	_part(_head, BoxMesh.new(), _plain(Color(0.08, 0.02, 0.04)), Vector3(0, -0.105, -0.155), Vector3(12, 0, 0), Vector3(0.24, 0.06, 0.05))
	for i in 5:
		_part(_head, _cone(0.018, 0.0, 0.055, 4), horn, Vector3(-0.09 + 0.045 * i, -0.09, -0.185))
	for side: float in [-1.0, 1.0]:
		_part(_head, _ball(), _plain(Color(0.95, 0.85, 0.3), 0.7), Vector3(0.105 * side, 0.07, -0.14), Vector3.ZERO, Vector3(0.17, 0.18, 0.13))
		_part(_head, _ball(), _plain(Color(0.02, 0.01, 0.02)), Vector3(0.095 * side, 0.065, -0.195), Vector3.ZERO, Vector3(0.085, 0.09, 0.05))
		_part(_head, BoxMesh.new(), skin, Vector3(0.105 * side, 0.15, -0.17), Vector3(0, 0, 20 * side), Vector3(0.17, 0.045, 0.08))
		_part(_head, _cone(0.0, 0.1, 0.42, 5), skin, Vector3(0.32 * side, 0.05, 0.03), Vector3(12, 0, -72 * side), Vector3(1, 1, 0.35))
		_part(_head, _cone(0.0, 0.045, 0.19, 5), horn, Vector3(0.11 * side, 0.22, 0.0), Vector3(-14, 0, -22 * side))
		var arm := _pivot(_body, Vector3(0.21 * side, 0.5, -0.02))
		_part(arm, _cone(0.045, 0.035, 0.34, 6), skin, Vector3(0, -0.16, 0))
		for k in 3:
			_part(arm, _cone(0.018, 0.0, 0.13, 4), horn, Vector3((k - 1) * 0.035, -0.38, 0), Vector3(0, 0, (k - 1) * 16))
		_arms.append(arm)
	var root: Node3D = _body
	for i in 5:
		var joint := _pivot(root, Vector3(0, 0.3, 0.18) if i == 0 else Vector3(0, 0.05, 0.12))
		_part(joint, _cone(0.026 - i * 0.003, 0.03 - i * 0.003, 0.15, 5), skin, Vector3(0, 0.02, 0.06), Vector3(68, 0, 0))
		_tail.append(joint)
		root = joint
	_part(root, _cone(0.0, 0.06, 0.12, 4), horn, Vector3(0, 0.06, 0.15), Vector3(68, 0, 0))
	_sack = _pivot(_body, Vector3(0.05, 0.6, 0.27))
	_part(_sack, _ball(), _hide(Color(0.5, 0.4, 0.26), 3), Vector3.ZERO, Vector3.ZERO, Vector3(0.42, 0.42, 0.36))
	_part(_sack, _cone(0.1, 0.05, 0.12, 6), _hide(Color(0.5, 0.4, 0.26), 3), Vector3(0, 0.24, 0))
	for i in 3:
		_part(_sack, _cone(0.07, 0.07, 0.02, 9), _plain(Color(1.0, 0.75, 0.2), 0.9), Vector3(-0.07 + i * 0.07, 0.31, 0), Vector3(70, i * 60, 20))
	_sack.visible = false


## Somebody gave it a helmet.
func _build_pumpkin() -> void:
	var rind := _hide(ORANGE.darkened(_luck.randf() * 0.2), 1)
	var iron := _hide(Color(0.36, 0.36, 0.42), 2)
	var rust := _hide(Color(0.36, 0.2, 0.14), 2)
	var fire := Color(1.0, 0.55, 0.12)
	var root := _hide(Color(0.3, 0.36, 0.16), 1)
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.26 * side, 0.34, 0))
		_part(hip, _cone(0.12, 0.09, 0.3, 6), root, Vector3(0, -0.14, 0))
		_part(hip, _ball(), root, Vector3(0, -0.28, -0.09), Vector3.ZERO, Vector3(0.24, 0.13, 0.4))
		_legs.append(hip)
	for i in 9:
		var angle := TAU * i / 9.0
		_part(_body, _ball(), rind, Vector3(sin(angle) * 0.34, 0.82, cos(angle) * 0.34), Vector3.ZERO, Vector3(0.66, 1.0, 0.66))
	_part(_body, _cone(0.06, 0.13, 0.34, 6), root, Vector3(0.04, 1.42, 0), Vector3(0, 0, -16))
	for side: float in [-1.0, 1.0]:
		_eyes.append(_part(_body, PrismMesh.new(), _plain(fire, 2.0), Vector3(0.2 * side, 0.98, -0.62), Vector3(-8, 0, 14 * side), Vector3(0.24, 0.2, 0.1)))
	for i in 6:  # teeth
		_eyes.append(_part(_body, PrismMesh.new(), _plain(fire, 2.0), Vector3(-0.3 + 0.12 * i, 0.64 + 0.05 * (i % 2) + 0.03 * absf(i - 2.5), -0.66 + 0.03 * absf(i - 2.5)), Vector3(4, 0, 180 if i % 2 else 0), Vector3(0.15, 0.2, 0.08)))
	_light = OmniLight3D.new()
	_light.light_color = fire
	_light.light_energy = 1.3
	_light.omni_range = 3.5
	_light.position = Vector3(0, 0.8, -1.0)
	_body.add_child(_light)
	# Plates that come off as it cracks; the last to go is the helmet
	for i in 3:
		var plate := _pivot(_body, Vector3(0, 0.8, 0), Vector3(0, [-62.0, 62.0, 180.0][i], 0))
		_part(plate, BoxMesh.new(), iron if i != 1 else rust, Vector3(0, 0.02, -0.69), Vector3(-4, 0, 4 - i * 5), Vector3(0.62, 0.66, 0.07))
		for k in 4:
			_part(plate, _ball(), rust if i != 1 else iron, Vector3(0.24 * (1 if k % 2 else -1), 0.26 if k < 2 else -0.22, -0.74), Vector3.ZERO, Vector3.ONE * 0.09)
		_plates.append(plate)
	var helmet := _pivot(_body, Vector3(0, 1.2, 0), Vector3(-7, 0, 5))
	_part(helmet, _cone(0.24, 0.56, 0.36, 10), iron, Vector3(0, 0.1, 0))
	_part(helmet, _cone(0.62, 0.62, 0.05, 12), rust, Vector3(0, -0.08, 0))
	_part(helmet, _cone(0.0, 0.08, 0.28, 6), iron, Vector3(0, 0.4, 0))
	_part(helmet, BoxMesh.new(), iron, Vector3(0, -0.14, -0.6), Vector3.ZERO, Vector3(0.09, 0.3, 0.05))
	_plates.append(helmet)


## A bed sheet that never forgave.
func _build_ghost() -> void:
	_phase = _luck.randf() * TAU
	_seen = 0.0
	solid = false
	var sheet := _hide(SHEET, 3)
	var patch := _hide(Color(0.5, 0.42, 0.55), 3)
	_part(_body, _ball(), sheet, Vector3(0, 1.18, 0), Vector3.ZERO, Vector3(0.62, 0.66, 0.6))
	_part(_body, _cone(0.3, 0.46, 0.8, 10), sheet, Vector3(0, 0.75, 0))
	_part(_body, BoxMesh.new(), patch, Vector3(0.17, 0.78, -0.37), Vector3(-10, -22, 12), Vector3(0.2, 0.2, 0.03))
	for i in 9:  # a torn hem
		var angle := TAU * i / 9.0
		var rag := _pivot(_body, Vector3(sin(angle) * 0.42, 0.4, cos(angle) * 0.42), Vector3(0, rad_to_deg(angle), 0))
		_part(rag, _cone(0.17, 0.02, 0.36 + 0.14 * (i % 3), 4), sheet, Vector3(0, -0.14 - 0.05 * (i % 3), 0), Vector3.ZERO, Vector3(1, 1, 0.35))
		_tail.append(rag)
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_body, Vector3(0.31 * side, 0.98, -0.05), Vector3(0, 0, 14 * side))
		_part(arm, _cone(0.1, 0.17, 0.52, 7), sheet, Vector3(0, -0.24, 0))
		for k in 3:
			_part(arm, _cone(0.03, 0.0, 0.2, 4), patch, Vector3((k - 1) * 0.07, -0.56, 0), Vector3(0, 0, (k - 1) * 14))
		_arms.append(arm)
		_eyes.append(_part(_body, _ball(), _plain(Color(0.03, 0.02, 0.05), 0.7), Vector3(0.12 * side, 1.23, -0.265), Vector3(0, 0, 14 * side), Vector3(0.14, 0.2, 0.08)))
	_part(_body, _ball(), _plain(Color(0.03, 0.01, 0.04)), Vector3(0, 1.0, -0.285), Vector3.ZERO, Vector3(0.17, 0.22, 0.07))
	_light = OmniLight3D.new()
	_light.omni_range = 3.5
	_light.position = Vector3(0, 1.0, -0.8)
	_body.add_child(_light)


func _pivot(parent: Node, where: Vector3, degrees := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = where
	n.rotation_degrees = degrees
	parent.add_child(n)
	return n


func _part(parent: Node, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m


static func _ball() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 10
	m.rings = 6
	return m


static func _cone(top: float, bottom: float, height: float, sides := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


static func _hide(color: Color, how: int) -> ShaderMaterial:
	return Outfits._hide(color, 0.9, how)


static func _plain(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m
