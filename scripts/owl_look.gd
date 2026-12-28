class_name OwlLook
extends Node3D
## An owl. The body sits still and the head follows you, further round than is polite. Faces -Z, its feet at the origin.

var watches: Variant = null  # a spot to look at, or nothing
var flying := false

var _tone := 0
var _head := Node3D.new()
var _body := Node3D.new()
var _wings: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _time := randf() * 20.0
var _letter: Node3D


func _init(tone := 0, size := 1.0) -> void:
	_tone = tone
	scale = Vector3.ONE * size


func _ready() -> void:
	var coat: Color = [Color(0.42, 0.28, 0.18), Color(0.62, 0.56, 0.48), Color(0.28, 0.22, 0.24), Color(0.56, 0.38, 0.2)][_tone % 4]
	var pale: Color = [Color(0.82, 0.68, 0.46), Color(0.9, 0.86, 0.78), Color(0.6, 0.52, 0.5), Color(0.92, 0.82, 0.64)][_tone % 4]
	var fur := LairPlace.paint(coat)
	var light := LairPlace.paint(pale)
	var dark := LairPlace.paint(coat.darkened(0.45))
	for m: StandardMaterial3D in [fur, light, dark]:
		Arena.wear(m)
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 2.0
	var horn := LairPlace.paint(Color(0.95, 0.62, 0.18))
	add_child(_body)
	LairPlace.part(_body, LairPlace.ball(10), fur, Vector3(0, 0.27, 0), Vector3(-8, 0, 0), Vector3(0.36, 0.52, 0.34))
	LairPlace.part(_body, LairPlace.ball(9), light, Vector3(0, 0.24, -0.06), Vector3(-8, 0, 0), Vector3(0.28, 0.42, 0.27))
	for i in 7:  # speckles
		LairPlace.part(_body, LairPlace.cone(0.0, 0.022, 0.05, 4), dark, Vector3(-0.07 + 0.07 * (i % 3), 0.34 - 0.07 * (i / 3), -0.185 + 0.012 * (i / 3)), Vector3(180, 0, 0), Vector3(1, 1, 0.5))
	LairPlace.part(_body, LairPlace.box(), dark, Vector3(0, 0.06, 0.17), Vector3(-32, 0, 0), Vector3(0.17, 0.03, 0.26))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			LairPlace.part(_body, LairPlace.cone(0.0, 0.016, 0.08, 4), horn, Vector3(0.08 * side + 0.025 * (k - 1), 0.02, -0.08), Vector3(-90, 0, 0))
		var wing := Node3D.new()
		wing.position = Vector3(0.16 * side, 0.4, 0.02)
		_body.add_child(wing)
		_wings.append(wing)
		LairPlace.part(wing, LairPlace.ball(8), fur, Vector3(0.02 * side, -0.14, 0.02), Vector3(8, 0, 4 * side), Vector3(0.08, 0.36, 0.25))
		for k in 4:  # feathers
			LairPlace.part(wing, LairPlace.box(), dark if k % 2 else light, Vector3(0.03 * side, -0.27 + 0.02 * absf(k - 1.5), -0.04 + 0.05 * k), Vector3(-6 + 6 * k, 0, 4 * side), Vector3(0.018, 0.16, 0.05))
	_head.position = Vector3(0, 0.52, -0.02)
	_body.add_child(_head)
	LairPlace.part(_head, LairPlace.ball(10), fur, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(0.36, 0.3, 0.3))
	LairPlace.part(_head, LairPlace.cone(0.0, 0.03, 0.09, 5), horn, Vector3(0, 0.05, -0.17), Vector3(-150, 0, 0))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(_head, LairPlace.ball(9), light, Vector3(0.08 * side, 0.09, -0.09), Vector3(0, -16 * side, 0), Vector3(0.18, 0.2, 0.12))
		LairPlace.part(_head, LairPlace.ball(9), LairPlace.paint(Color(1.0, 0.75, 0.2), 0.9), Vector3(0.08 * side, 0.1, -0.125), Vector3.ZERO, Vector3(0.12, 0.12, 0.08))
		LairPlace.part(_head, LairPlace.ball(8), LairPlace.paint(Color(0.02, 0.02, 0.03)), Vector3(0.078 * side, 0.1, -0.15), Vector3.ZERO, Vector3(0.072, 0.076, 0.05))
		LairPlace.part(_head, LairPlace.cone(0.0, 0.045, 0.15, 5), dark, Vector3(0.13 * side, 0.24, -0.02), Vector3(0, 0, -24 * side))
		var lid := LairPlace.part(_head, LairPlace.ball(9), fur, Vector3(0.08 * side, 0.1, -0.125), Vector3.ZERO, Vector3(0.14, 0.14, 0.1))
		_lids.append(lid)


## Something in its beak, until it has given it to you.
func hold_letter(on: bool) -> void:
	if on == (_letter != null):
		return
	if _letter:
		_letter.queue_free()
		_letter = null
		return
	_letter = Node3D.new()
	_letter.position = Vector3(0, -0.02, -0.2)
	_letter.rotation_degrees = Vector3(12, 0, 6)
	_head.add_child(_letter)
	LairPlace.part(_letter, LairPlace.box(), LairPlace.paint(Color(0.86, 0.78, 0.58), 0.25), Vector3.ZERO, Vector3.ZERO, Vector3(0.24, 0.15, 0.012))
	LairPlace.part(_letter, LairPlace.cone(0.026, 0.026, 0.02, 8), LairPlace.paint(Color(0.8, 0.12, 0.12), 0.3), Vector3(0, 0, -0.008), Vector3(90, 0, 0))


func _process(delta: float) -> void:
	_time += delta
	var blink := fposmod(_time, 5.3)
	var shut := clampf(1.0 - absf(blink - 0.14) / 0.12, 0.0, 1.0)
	for lid in _lids:
		lid.visible = shut > 0.1
		lid.scale.y = 0.14 * shut + 0.001
	if flying:
		var beat := sin(_time * 7.5)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			_wings[i].rotation = Vector3(0, 0, side * (1.75 + 0.75 * beat))
			_wings[i].scale = Vector3(1.0, 2.6, 1.7)
		_body.position.y = -0.09 * beat
		_body.rotation.x = -0.5
		_head.rotation = Vector3(0.45, 0, 0)
		return
	_body.rotation.x = 0.0
	_body.scale = Vector3.ONE * (1.0 + 0.012 * sin(_time * 1.8))
	for i in 2:
		_wings[i].scale = Vector3.ONE
		_wings[i].rotation = Vector3(0, 0, (-1.0 if i == 0 else 1.0) * 0.45 * maxf(0.0, sin(_time * 0.43) - 0.93) * 12.0 * absf(sin(_time * 14.0)))
	var turn := 0.5 * sin(floorf(_time * 0.4) * 2.3)
	var nod := 0.0
	if watches != null:
		var to: Vector3 = _body.to_local(watches) - _head.position
		turn = clampf(atan2(-to.x, -to.z), -2.8, 2.8)
		nod = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.7)
	_head.rotation.y = lerpf(_head.rotation.y, turn, minf(1.0, delta * 7.0))
	_head.rotation.x = lerpf(_head.rotation.x, nod, minf(1.0, delta * 7.0))
	_head.rotation.z = 0.28 * sin(floorf(_time * 0.31) * 1.9) * (1.0 if watches != null else 0.3)
