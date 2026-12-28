class_name Zone
extends Node3D
## A spell that stays in the arena: the Ring of Fire, the Ice Wall or a Snapjaw.
## It exists on every machine, but only the server burns, blocks shots and ends it.

const BURN_EVERY := 0.5
## A Snapjaw from a seed has this much power, more than any drawing gives. It stays, and opens up again after a bite.
const SEEDED := 2.6
const SEED_LIFE := 600.0
const DIGESTS := 3.0
const RISES := 0.25  # how long an Ice Wall takes to come up

var game: Game
var spell := ""
var caster := 0
var id := 0
var power := 1.0
var _life := 0.0
var _burn := 0.0
var _age := 0.0
var _jaws: Array[Node3D] = []
var _fed := false
var _struck: Array[Player] = []  # by the ice as it came up
var prey: Player  # server only: who a Snapjaw holds


func _ready() -> void:
	var data: Dictionary = Spells.DATA[spell]
	_life = data.duration * (power if spell == "ice_wall" else 1.0)
	if spell == "ice_wall":
		_build_wall(data)
	elif spell == "snapjaw":
		_jaws = Plants.snapjaw(self)
		if seeded():
			_life = SEED_LIFE
	else:
		_build_ring(data)


func seeded() -> bool:
	return spell == "snapjaw" and power >= SEEDED


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_life -= delta
	_age += delta
	if _life <= 0.0:
		game.server_remove_zone(id)
	elif spell == "fire_ring":
		_burn_things(delta)
	elif spell == "ice_wall":
		_freeze_things(delta)
	elif spell == "snapjaw" and not _fed and _age > Spells.DATA.snapjaw.wakes:
		_look_for_food()


func _burn_things(delta: float) -> void:
	var data: Dictionary = Spells.DATA.fire_ring
	game.server_burn_projectiles(caster, global_position, data.radius)
	_burn -= delta
	if _burn > 0.0:
		return
	game.server_kill_plants(global_position, global_position, data.radius, caster, "fire_ring")
	for p: Player in game.players.values():  # it sets a whirlwind alight
		if game.crew.on and p.whirl_time > 0.0 and p.global_position.distance_to(global_position) < data.radius:
			game.crew.server_blaze(p)
	for enemy in game.foes_of(caster):
		if enemy.global_position.distance_to(global_position) < data.radius:
			_burn = BURN_EVERY
			game._server_damage(enemy, data.damage * BURN_EVERY * power, power > 1.25, game.players.get(caster), true)


## Its spikes throw you back when they come up under you. After that the ice bites whoever touches it.
func _freeze_things(delta: float) -> void:
	var data: Dictionary = Spells.DATA.ice_wall
	var rising := _age < RISES
	_burn -= delta
	if not rising and _burn > 0.0:
		return
	var bitten := false
	for foe in game.foes_of(caster):
		if foe in _struck and rising:
			continue
		var at := to_local(foe.global_position)
		var reach: float = 0.5 * foe.body_size()
		if absf(at.x) > data.size.x / 2.0 + reach or absf(at.z) > data.size.z / 2.0 + reach or at.y < -1.0 or at.y > data.size.y - 0.3:
			continue
		foe.slow_time = maxf(foe.slow_time, data.slow)
		if rising:
			_struck.append(foe)
			game._push.rpc(foe.peer_id, -global_basis.z * 9.0 + Vector3.UP * 5.0)
			game._show_burst.rpc(foe.chest_position(), "ice", 1.0)
			game._server_damage(foe, data.damage * power, power > 1.25, game.players.get(caster), true)
		else:
			bitten = true
			game._server_damage(foe, data.frost * BURN_EVERY * power, false, game.players.get(caster), true)
	if bitten:
		_burn = BURN_EVERY


func _look_for_food() -> void:
	var data: Dictionary = Spells.DATA.snapjaw
	for foe in game.foes_of(caster):
		var gap := foe.global_position - global_position
		if Vector2(gap.x, gap.z).length() < data.radius and absf(gap.y) < 0.6:
			foe.root_time = data.hold * minf(power, 1.5)
			if not seeded():
				_life = foe.root_time
			prey = foe
			game.server_bite(self, foe)
			return


## Runs on every machine.
func bite(where: Vector3) -> void:
	_fed = true
	global_position = where
	for jaw in _jaws:
		var snap := jaw.create_tween()
		snap.tween_property(jaw, "rotation:z", Plants.SHUT, 0.09)
		if seeded():
			snap.tween_property(jaw, "rotation:z", Plants.AJAR, 0.5).set_delay(DIGESTS - 0.6)
	if seeded():
		await get_tree().create_timer(DIGESTS, false).timeout
		_fed = false


func _build_ring(data: Dictionary) -> void:
	for layer: Array in [[SpellLooks.FIRE, 0.26, 130], [SpellLooks.SMOKE, 0.3, 26]]:
		var smoke: bool = layer[0] == SpellLooks.SMOKE
		var flames := SpellLooks._spray(SpellLooks._ball() if smoke else SpellLooks._tongue(), layer[0], layer[2], 1.3 if smoke else 0.65, layer[1], 1.0, 2.6, Vector3.ZERO, smoke)
		SpellLooks._circle(flames, data.radius, 12.0)
		flames.emission_ring_inner_radius = data.radius - 0.25
		flames.preprocess = 0.3
		add_child(flames)
	var light := OmniLight3D.new()
	light.position.y = 1.0
	light.light_color = data.color
	light.light_energy = 3.5
	light.omni_range = data.radius * 2.5
	add_child(light)


func _build_wall(data: Dictionary) -> void:
	var size: Vector3 = data.size
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("zone", id)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = size.y / 2.0
	body.add_child(shape)
	add_child(body)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.6, 0.88, 1.0, 0.8)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = Color(0.2, 0.5, 0.8)
	ice.emission_energy_multiplier = 0.5
	ice.roughness = 0.15
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var count := 8
	for i in count:
		var spike := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 5
		mesh.bottom_radius = 0.42
		mesh.top_radius = 0.16
		mesh.height = size.y * rng.randf_range(0.92, 1.25)
		spike.mesh = mesh
		spike.material_override = ice
		spike.position = Vector3((float(i) / (count - 1) - 0.5) * (size.x - 0.5), mesh.height / 2.0, rng.randf_range(-0.08, 0.08))
		spike.rotation = Vector3(0, rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		add_child(spike)
		var top := spike.position.y
		spike.position.y = -top
		create_tween().tween_property(spike, "position:y", top, 0.18 + rng.randf() * 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
