class_name Frog
extends Node3D
## Sits on the lily pads and the stones of the pond. Come near and it hops away from you; keep
## after it and it dives, and stays down until you are gone.

const SHY := 2.6  # how near you can get
const HOP := 0.42  # seconds in the air

var game: Game
var perches: Array[Vector3] = []
var at := 0
var under := false

var _body := Node3D.new()
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := -1.0  # seconds into the hop, or -1 when it sits
var _rest := 0.0
var _hops := 0  # in a row
var _calm := 0.0
var _next_croak := 6.0


func _ready() -> void:
	for pad in LairGrounds.PADS:
		perches.append(LairGrounds.POND + pad + Vector3.UP * 0.11)
	for i in 6:
		var angle := TAU * i / 6.0 + 0.3
		perches.append(LairGrounds.POND + Vector3(sin(angle) * 2.7, 0.24, cos(angle) * 2.3))
	add_child(_body)
	_body.position = perches[at]
	_ball(Color(0.3, 0.62, 0.2), Vector3.ZERO, Vector3(0.34, 0.24, 0.36))
	for side: float in [-1.0, 1.0]:
		_ball(Color(0.95, 0.95, 0.85), Vector3(0.09 * side, 0.15, 0.08), Vector3.ONE * 0.15, 0.3)
		_ball(Color(0.03, 0.03, 0.03), Vector3(0.09 * side, 0.16, 0.14), Vector3.ONE * 0.07)
		_ball(Color(0.24, 0.52, 0.17), Vector3(0.17 * side, -0.03, -0.08), Vector3(0.13, 0.16, 0.26))
		_ball(Color(0.24, 0.52, 0.17), Vector3(0.12 * side, -0.09, 0.15), Vector3(0.1, 0.05, 0.14))


func _process(delta: float) -> void:
	if _hop >= 0.0:
		_fly(delta)
		return
	var scare := _nearest()
	var away := _flat(scare, _body.position)
	_rest -= delta
	if under:
		_calm = _calm + delta if _flat(scare, LairGrounds.POND) > 5.5 else 0.0
		if _calm > 2.5:
			_surface()
		return
	var breath := sin(Time.get_ticks_msec() / 260.0) * 0.04
	_body.scale = Vector3(1.0 - breath, 1.0 + breath, 1.0)
	if _rest < -3.0:
		_hops = 0
	if away < SHY and _rest < 0.0:
		_flee(scare)
	elif away < 9.0:
		_next_croak -= delta
		if _next_croak < 0.0:
			_next_croak = randf_range(7.0, 16.0)
			game.sounds.play_at("croak", _body.global_position)


## To the perch that is furthest from you and not past you. If none is safe, into the water.
func _flee(from: Vector3) -> void:
	var best := -1
	var furthest := SHY + 0.3
	for i in perches.size():
		var off := _flat(perches[i], from)
		var past := (perches[i] - _body.position).normalized().dot((from - _body.position).normalized()) > 0.5
		if i != at and not past and off > furthest:
			furthest = off
			best = i
	_hops += 1
	under = best < 0 or _hops > 3
	at = maxi(best, 0)
	_from = _body.position
	_to = LairGrounds.POND + (_body.position - LairGrounds.POND) * 0.35 + Vector3.DOWN * 0.3 if under else perches[at]
	var way := (_to - _from) * Vector3(1, 0, 1)
	if way.length() > 0.05:
		_body.rotation.y = atan2(way.x, way.z)
	_hop = 0.0
	game.sounds.play_at("croak", _body.global_position)


func _fly(delta: float) -> void:
	_hop += delta
	var part := minf(_hop / HOP, 1.0)
	_body.position = _from.lerp(_to, part) + Vector3.UP * sin(part * PI) * (0.35 + 0.2 * _from.distance_to(_to))
	_body.scale = Vector3(0.85, 0.85, 1.3) if part < 1.0 else Vector3.ONE
	if part < 1.0:
		return
	_hop = -1.0
	_rest = 0.25
	if under:
		_calm = 0.0
		_body.visible = false
		var where := Vector3(_to.x, 0.05, _to.z)
		Effects.shockwave(game.effects, where, Color(0.4, 0.7, 1.0), 0.9)
		game.sounds.play_at("splash", where)


func _surface() -> void:
	_hops = 0
	under = false
	at = randi_range(0, LairGrounds.PADS.size() - 1)
	_body.visible = true
	_from = perches[at] + Vector3.DOWN * 0.4
	_to = perches[at]
	_hop = HOP * 0.5
	_body.position = _from


func _nearest() -> Vector3:
	var best := Vector3.INF
	for mage: Player in game.players.values():
		if best == Vector3.INF or _flat(mage.global_position, _body.position) < _flat(best, _body.position):
			best = mage.global_position
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _ball(color: Color, where: Vector3, size: Vector3, shine := 0.0) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.mesh.radial_segments = 8
	ball.mesh.rings = 5
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 0.6
	if shine > 0.0:
		skin.emission_enabled = true
		skin.emission = color
		skin.emission_energy_multiplier = shine
	ball.material_override = skin
	ball.position = where
	ball.scale = size
	_body.add_child(ball)
